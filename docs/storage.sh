#!/bin/bash
# Gestione avanzata storage QEMU con validazione dinamica

declare -A used_sata_ports=()

# Trova prossima porta SATA disponibile
get_next_available_port() {
    local profile=$1
    for ((port=0; port<6; port++)); do
        local port_key="${profile}_${port}"
        [[ ! -v used_sata_ports["$port_key"] ]] && {
            used_sata_ports["$port_key"]=1
            echo $port
            return
        }
    done
    die "Nessuna porta SATA disponibile per: $profile"
}

# Analizza stringa parametri in array associativo
parse_params() {
    local -n out_ref=$1
    local params_str=$2
    for param in $params_str; do
        if [[ "$param" == *=* ]]; then
            IFS='=' read -r k v <<< "$param"
            out_ref["$k"]="$v"
        else
            out_ref["$param"]="on"
        fi
    done
}

# Risolve valori dinamici {custom}
resolve_dynamic_value() {
    local value="$1"
    local type="$2"
    local param="$3"
    
    if [[ "$value" =~ ^{([a-z]+)}$ ]]; then
        local special_type="${BASH_REMATCH[1]}"
        local dynamic_key="_dynamic/$type/$param/$special_type"
        
        [[ -v VM_STORAGE_TYPE_DEFAULTS["$dynamic_key"] ]] || 
            die "Valore dinamico {$special_type} non definito per $type/$param"
        
        local expr_str="${VM_STORAGE_TYPE_DEFAULTS[$dynamic_key]}"
        [[ "$expr_str" == *"VM_"* ]] && {
            result=$(eval "echo \$(( $expr_str ))")
            echo "$result"
        } || echo "$expr_str"
    else
        echo "$value"
    fi
}

# Ottiene parametro con gerarchia di fallback
get_storage_param() {
    local -n params_ref=$1
    local param=$2
    local type=${3:-}
    local profile=${4:-"default"}
    
    # Cerca in ordine: dispositivo -> profilo tipo -> default tipo
    [[ -v params_ref["$param"] ]] && { echo "${params_ref["$param"]}"; return; }
    
    local keys=(
        "$type/$profile/$param"
        "$type/default/$param"
    )
    
    for key in "${keys[@]}"; do
        [[ -v VM_STORAGE_TYPE_DEFAULTS["$key"] ]] && {
            echo "${VM_STORAGE_TYPE_DEFAULTS["$key"]}"
            return
        }
    done
    
    echo ""
}

# Ordina dispositivi per parametro 'order'
get_ordered_keys() {
    declare -A orders
    for key in "${!VM_STORAGE_DEVICES[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_DEVICES[$key]}"
        orders["$key"]=${params["order"]:-100}
    done
    
    while IFS= read -r line; do
        echo "${line#*:}"
    done < <(for key in "${!orders[@]}"; do echo "${orders[$key]}:$key"; done | sort -n)
}

# Verifica se file è bloccato da processi
check_file_lock() {
    local file=$1
    command -v lsof >/dev/null && sudo lsof "$file" >/dev/null 2>&1 && 
        die "File bloccato: $file (lsof)"
    command -v fuser >/dev/null && sudo fuser "$file" >/dev/null 2>&1 && 
        die "File bloccato: $file (fuser)"
}

# Imposta permessi file corretti
set_file_permissions() {
    local file=$1
    local readonly=$2
    [[ "$readonly" == "true" ]] && {
        [[ -r "$file" ]] || sudo chmod a+r "$file" || die "chmod fallito su $file"
    } || {
        [[ -r "$file" ]] || sudo chmod u+r "$file" || die "chmod u+r fallito"
        [[ -w "$file" ]] || sudo chmod u+w "$file" || die "chmod u+w fallito"
    }
}

# Configura dispositivo block generico
setup_block_device() {
    local -n p_ref=$1
    local -n a_ref=$2
    
    local type=${p_ref["type"]}
    local file=${p_ref["file"]}
    local id=${p_ref["id"]}
    
    # Parametri con fallback
    local format=$(get_storage_param p_ref "$DEVICE_PARAM_FORMAT_NAME" "$type")
    local cache=$(get_storage_param p_ref "$DEVICE_PARAM_CACHE_NAME" "$type")
    local aio=$(get_storage_param p_ref "$DEVICE_PARAM_AIO_NAME" "$type")
    local discard=$(get_storage_param p_ref "discard" "$type")
    local detect_zeroes=$(get_storage_param p_ref "detect-zeroes" "$type")
    local readonly_value=$(get_storage_param p_ref "$DEVICE_PARAM_READONLY_NAME" "$type")
    local readonly_opt=$([[ "$readonly_value" == "true" ]] && echo ",readonly=on")
    
    # Costruisci opzioni avanzate
    local advanced_opts=""
    [[ -n "$cache" ]] && advanced_opts+=",cache=$cache"
    [[ -n "$aio" ]] && advanced_opts+=",aio=$aio"
    [[ -n "$discard" ]] && advanced_opts+=",discard=$discard"
    [[ -n "$detect_zeroes" ]] && advanced_opts+=",detect-zeroes=$detect_zeroes"
    
    a_ref+=("-drive" "file=$file,if=none,format=$format,id=$id$readonly_opt$advanced_opts")
}

# Configura dispositivi speciali (OVMF/CDROM)
setup_special_device() {
    local -n p_ref=$1
    local -n a_ref=$2
    
    local type=${p_ref["type"]}
    local file=${p_ref["file"]}
    local readonly_value=${p_ref["readonly"]:-"false"}
    local readonly_opt=$([[ "$readonly_value" == "true" ]] && echo ",readonly=on")
    
    case "$type" in
        ovmf-vars|ovmf-code)
            a_ref+=("-drive" "file=$file,format=raw,if=pflash$readonly_opt")
            ;;
        $DEVICE_TYPE_CDROM_NAME)
            a_ref+=("-drive" "file=$file,media=cdrom,readonly=on")
            ;;
    esac
}

# Prepara dispositivi storage finali
prepare_storage_arguments() {
    VM_STORAGE_FINAL=()
    VM_STORAGE_FINAL_KEYS=()
    local device_counter=0
    
    while read -r key; do
        declare -A params
        parse_params params "${VM_STORAGE_DEVICES[$key]}"
        local type=${params["type"]}
        local profile=${params["profile"]:-"default"}
        local enabled_value=$(get_storage_param params "enabled" "$type" "$profile")
        
        [[ "$enabled_value" != "true" ]] && continue
        
        # Risolvi valori dinamici
        for p in "${!params[@]}"; do
            [[ "${params[$p]}" =~ {.*} ]] && 
                params[$p]=$(resolve_dynamic_value "${params[$p]}" "$type" "$p")
        done
        
        local pathfile=${params["file"]}
        [[ -e "$pathfile" ]] || die "File non trovato: $pathfile"
        
        local readonly=${params["readonly"]:-"false"}
        [[ "$readonly" != "true" ]] && check_file_lock "$pathfile"
        set_file_permissions "$pathfile" "$readonly"
        
        device_counter=$((device_counter + 1))
        local id_formatted=$(printf "%02d" "$device_counter")
        local unique_key="$id_formatted/${params["type"]}/${key}"
        params["id"]="${params["type"]}_${id_formatted}"
        
        # Salva parametri finali
        local param_str=""
        for k in "${!params[@]}"; do
            param_str+="$k=${params[$k]} "
        done
        VM_STORAGE_FINAL["$unique_key"]="${param_str%% }"
        VM_STORAGE_FINAL_KEYS+=("$unique_key")
    done < <(get_ordered_keys)
}

# Costruisci argomenti QEMU per storage
build_qemu_storage_args() {
    local -n args_ref=$1
    args_ref=()
    
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        
        case "$type" in
            DEVICE_TYPE_SCSI_NAME|sata|nvme|virtio|ide)
                setup_block_device params args_ref
                ;;
            ovmf-vars|ovmf-code|$DEVICE_TYPE_CDROM_NAME)
                setup_special_device params args_ref
                ;;
        esac
    done
}