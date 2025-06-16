# File: modules/storage.sh

VALID_STORAGE_PARAMS=("type" "file" "format" "cache" "aio" "discard" "detect-zeroes" 
                      "enabled" "readonly" "driver" "iothread" "queues" "controller" 
                      "native" "order" "id")

# Funzione per analizzare i parametri
parse_params() {
    local -n _out=$1
    local params_str=$2
    for param in $params_str; do
        if [[ "$param" == *=* ]]; then
            IFS='=' read -r k v <<< "$param"
            _out["$k"]="$v"
        else
            _out["$param"]="on"
        fi
    done
}

# Funzione per ottenere parametri con fallback
get_storage_param() {
    local -n _params=$1
    local param=$2
    local type=${3:-}
    
    # 1. Valore specifico del dispositivo
    [[ -v _params["$param"] ]] && {
        echo "${_params[$param]}"
        return
    }
    
    # 2. Default per tipo dispositivo
    [[ -n "$type" ]] && {
        local type_param="$type/$param"
        [[ -v VM_STORAGE_TYPE_DEFAULTS["$type_param"] ]] && {
            echo "${VM_STORAGE_TYPE_DEFAULTS[$type_param]}"
            return
        }
    }
    
    # 3. Default globale
    [[ -v VM_STORAGE_TYPE_DEFAULTS["$param"] ]] && {
        echo "${VM_STORAGE_TYPE_DEFAULTS[$param]}"
        return
    }
    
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

# Controlla se un file è bloccato
check_file_lock() {
    local file=$1
    if command -v lsof >/dev/null; then
        # Ignora i file system speciali (come fuse.portal)
        if ! [[ "$file" =~ ^/run/user/[0-9]+/doc ]]; then
            if sudo lsof "$file" >/dev/null 2>&1; then
                die "File bloccato: $file (lsof)"
            fi
        fi
    fi
    
    if command -v fuser >/dev/null; then
        if sudo fuser "$file" >/dev/null 2>&1; then
            die "File bloccato: $file (fuser)"
        fi
    fi
}

# Imposta i permessi del file
set_file_permissions() {
    local file=$1
    local readonly=$2
    if [[ "$readonly" == "true" ]]; then
        if [[ ! -r "$file" ]]; then
            sudo chmod a+r "$file" || die "chmod fallito su $file"
            log_debug "Impostato file: $file in sola lettura"
        fi
    else
        if [[ ! -r "$file" ]]; then
            sudo chmod u+r "$file" || die "chmod u+r fallito su $file"
            log_debug "Impostato file: $file anche in lettura"
        fi
        if [[ ! -w "$file" ]]; then
            sudo chmod u+w "$file" || die "chmod u+w fallito su $file"
            log_debug "Impostato file: $file anche in scrittura"
        fi
    fi
}

# Prepara dispositivi finali
prepare_storage_arguments() {
    log_debug "Validazione configurazione storage ..."
    
    # Validazione tipi supportati
    for key in "${!VM_STORAGE_DEVICES[@]}"; do
        declare -A tmp_params
        parse_params tmp_params "${VM_STORAGE_DEVICES[$key]}"
        local type=${tmp_params["type"]}

        if [[ -z "${VM_STORAGE_TYPE_DEFAULTS["$type/driver"]+set}" ]]; then
            valid_types=()
            for k in "${!VM_STORAGE_TYPE_DEFAULTS[@]}"; do
                [[ "$k" == */driver ]] && valid_types+=("${k%%/driver}")
            done
            die "Tipo dispositivo non supportato: '$type'. Tipi validi: ${valid_types[*]}"
        fi
    done
    log_debug "Tipi dispositivo validi"

    log_debug "Elaborazione dispositivi ..."
    VM_STORAGE_FINAL=()
    VM_STORAGE_FINAL_KEYS=()
    local device_counter=0
    while read -r key; do
        local -A params=()
        parse_params params "${VM_STORAGE_DEVICES[$key]}"
        local type=${params["type"]}

        # DEBUG
        log_debug "--- Dispositivo: $key ---"
        log_debug "Parametri RAW: ${VM_STORAGE_DEVICES[$key]}"
        
        # verifica se il dispositivo è abilitato
        local enabled_value=""
        if [[ -v params["enabled"] ]]; then
            enabled_value="${params["enabled"]}"
        else
            enabled_value="${VM_STORAGE_TYPE_DEFAULTS[$type/enabled]}"
        fi
        if [[ "$enabled_value" != "true" ]]; then
            log_debug "Dispositivo $key disabilitato"
            continue
        fi

        # Integrazione dei parametri, di default solo se non definiti
        for default_key in "${!VM_STORAGE_TYPE_DEFAULTS[@]}"; do
            if [[ "$default_key" == "$type/"* ]]; then
                local param="${default_key#*/}"
                if [[ ! -v params["$param"] ]]; then
                    params["$param"]="${VM_STORAGE_TYPE_DEFAULTS[$default_key]}"
                    log_debug "Impostato (default) $param=${params[$param]}"
                else
                    log_debug "Parametro $param già impostato: ${params[$param]}"
                fi
            fi
        done

        # controllo esistenza file
        local pathfile=${params["file"]}
        if [[ ! -e "$pathfile" ]]; then
            die "File non trovato: $pathfile"
        fi

        # Lock se RW
        local readonly=${params["readonly"]}
        if [[ "${readonly,,}" != "true" ]]; then
            check_file_lock "$pathfile" || die
        fi

        # Permessi
        set_file_permissions "$pathfile" "$readonly"

        device_counter=$((device_counter + 1))
        local id_formatted="$(printf "%02d" "$device_counter")"
        local unique_key="$id_formatted/${params["type"]}/${key}"
        params["id"]="${params["type"]}_${id_formatted}" 
        # Aggiungi dispositivo finale
        local param_str=""
        for k in "${!params[@]}"; do
            param_str+="$k=${params[$k]} "
        done
        VM_STORAGE_FINAL["$unique_key"]="${param_str%% }"
        VM_STORAGE_FINAL_KEYS+=("$unique_key")

        log_debug "Dispositivo abilitato: $key"
    done < <(get_ordered_keys)

    log_debug "Dispositivi configurati:"
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        local -A params=()
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        log_debug "  $key: type=${params["type"]}, file=${params["file"]}"

        # DEBUG: mostra tutti i parametri
        for param_key in "${!params[@]}"; do
            log_debug "    $param_key=${params[$param_key]}"
        done
    done

    log_debug "Configurazione storage completata"
}


# Costruisci argomenti QEMU per storage (solo i drive)
build_qemu_storage_args() {
    local -n args_ref=$1
    args_ref=()
    
    log_debug "Generazione argomenti storage per ${#VM_STORAGE_FINAL_KEYS[@]} dispositivi"
    
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        
        local type=${params["type"]}
        local file=${params["file"]}
        local id=${params["id"]}
        local format=${params["format"]:-raw}
        local readonly=${params["readonly"]}
        
        # Gestione readonly (QEMU usa "on" o "off")
        local readonly_opt=""
        [[ "${readonly,,}" == "true" ]] && readonly_opt=",readonly=on"
        
        # Genera solo parametri drive base
        case "$type" in
            ovmf-vars | ovmf-code)
                args_ref+=("-drive" "file=$file,format=raw,if=pflash$readonly_opt")
                ;;
            cdrom)
                args_ref+=("-drive" "file=$file,media=cdrom,readonly=on")
                ;;
            *)
                # Per gli altri tipi creiamo un drive if=none
                args_ref+=("-drive" "file=$file,if=none,format=$format,id=$id$readonly_opt")
                ;;
        esac
        log_debug "Drive $type: file=$file, id=$id"
    done
}

# Verifica validità parametri
validate_storage_params() {
    local -n _device_params=$1
    for param in "${!_device_params[@]}"; do
        if ! printf '%s\n' "${VALID_STORAGE_PARAMS[@]}" | grep -qx "$param"; then
            die "Parametro non valido: '$param'. Valori accettati: ${VALID_STORAGE_PARAMS[*]}"
        fi
        
        # Validazione valori booleani
        if [[ "$param" == "enabled" || "$param" == "readonly" || "$param" == "iothread" ]]; then
            local value="${_device_params[$param],,}"
            if [[ "$value" != "true" && "$value" != "false" ]]; then
                die "Valore non valido per '$param': ${_device_params[$param]}. Deve essere 'true' o 'false'."
            fi
        fi
    done
}