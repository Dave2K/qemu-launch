# File: modules/storage_manager.sh
#!/bin/bash

declare -gA CONTROLLERS_CREATED=()
declare -gA VM_STORAGE_FINAL
declare -ga VM_STORAGE_FINAL_KEYS

# Carica tutti i moduli storage
load_storage_modules() {
    local storage_dir="${MODULES_PATH}/storage"
    
    for module in "$storage_dir"/*.sh; do
        [[ -f "$module" ]] || continue
        source "$module"
        log_debug "Caricato modulo storage: $(basename "$module")"
    done
}

# Inizializza il sistema storage
init_storage_system() {
    load_storage_modules
    CONTROLLERS_CREATED=()
}

# Analizza stringa parametri in array associativo
parse_params() {
    local -n out_ref=$1
    local params_str=$2
    for param in ${params_str//,/ }; do
        if [[ "$param" == *=* ]]; then
            IFS='=' read -r k v <<< "$param"
            out_ref["$k"]="$v"
        else
            out_ref["$param"]="on"
        fi
    done
}

# Costruisce gli argomenti QEMU per i dispositivi storage
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()
    
    log_debug "Preparazione argomenti QEMU per storage ..."
    init_storage_system
    
    # Contatore per ID dispositivi (come nel tuo codice originale)
    local device_counter=0
    
    # Validazione e creazione liste associative

    # Fase 1: Crea controller per ogni profilo unico
    declare -A profile_controllers
    for key in "${!VM_STORAGE_DEVICES[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_DEVICES[$key]}"
        local type=${params["type"]}
        local profile=${params["profile"]:-"default"}
        local controller_key="${type}_${profile}"
        
        [[ "$type" =~ ^(scsi|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|virtio)$ ]] || continue
        [[ -v profile_controllers["$controller_key"] ]] && continue
        
        case "$type" in
            $DEVICE_TYPE_SCSI_NAME) scsi_create_controller params args_ref "$profile" ;;
            $DEVICE_TYPE_SATA_NAME) sata_create_controller params args_ref "$profile" ;;
            $DEVICE_TYPE_NVME_NAME) nvme_create_controller params args_ref "$profile" ;;
            $DEVICE_TYPE_VIRTO_NAME) virtio_create_controller params args_ref "$profile" ;;
        esac
        
        profile_controllers["$controller_key"]=1
    done

    # Fase 2: Collega dispositivi in ordine
    while IFS= read -r key; do
        declare -A params
        parse_params params "${VM_STORAGE_DEVICES[$key]}"
        local type=${params["type"]}
        local profile=${params["profile"]:-"default"}
        
        # GENERAZIONE ID COME NEL TUO CODICE ORIGINALE
        device_counter=$((device_counter + 1))
        local id_formatted=$(printf "%02d" "$device_counter")
        local unique_id="${type}_${id_formatted}"  # Formato: tipo_numero (es: scsi_01)
        params["id"]="$unique_id"  # Imposta l'ID nel parametri
        
        # Gestione specifica per tipo dispositivo
        case "$type" in
            DEVICE_TYPE_SCSI_NAME) scsi_attach_device params args_ref "$profile" ;;
            $DEVICE_TYPE_SATA_NAME) sata_attach_device params args_ref "$profile" ;;
            $DEVICE_TYPE_NVME_NAME) nvme_attach_device params args_ref "$profile" ;;
            virtio) virtio_attach_device params args_ref ;;
            ide) ide_attach_device params args_ref ;;
            $DEVICE_TYPE_CDROM_NAME) cdrom_attach_device params args_ref ;;
            ovmf-code|ovmf-vars) ovmf_handler params args_ref "$profile" ;;
        esac
        
    done < <(get_ordered_keys)
    
    log_debug "Preparazione argomenti QEMU per storage completata"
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

validate_param() {
    local type=$1 profile=$2 param=$3
    local key_specific="${type}/${profile}/${param}"
    local key_default="${type}/default/${param}"
    
    if [[ ! -v VM_STORAGE_TYPE_DEFAULTS["$key_specific"] && ! -v VM_STORAGE_TYPE_DEFAULTS["$key_default"] ]]; then
        die "Parametro non valido: '$param' per tipo '$type' e profilo '$profile'"
    fi
}

# Ottieni parametro con fallback
get_storage_param() {
    local -n __ref=$1
    local param=$2 type=$3 profile=$4
    
    [[ -v __ref["$param"] ]] && {
        echo "${__ref["$param"]}"
        return
    }
    
    local profile_key="${type}/${profile}/${param}"
    [[ -v VM_STORAGE_TYPE_DEFAULTS["$profile_key"] ]] && {
        echo "${VM_STORAGE_TYPE_DEFAULTS["$profile_key"]}"
        return
    }
    
    local default_key="${type}/default/${param}"
    [[ -v VM_STORAGE_TYPE_DEFAULTS["$default_key"] ]] && {
        echo "${VM_STORAGE_TYPE_DEFAULTS["$default_key"]}"
        return
    }
    
    die "Parametro non trovato: '$param' per tipo '$type'"
}