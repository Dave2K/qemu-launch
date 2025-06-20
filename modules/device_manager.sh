#!/bin/bash
# File: modules/device_manager.sh
# Sistema avanzato di gestione dispositivi con struttura dati gerarchica
# Utilizza VM_CONFIG per memorizzare i parametri con chiavi nel formato: index|type|profile|param

# Carica i moduli per la gestione specifica dei dispositivi
load_device_modules() {
    local devices_dir="${BASH_SOURCE%/*}/device"
    
    for module in "$devices_dir"/*.sh; do
        [[ -f "$module" ]] || continue
        source "$module"
        log_debug "Caricato modulo dispositivo: $(basename "$module")"
    done
}

# Funzioni di accesso alla configurazione globale
get_global_device_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    echo "${VM_CONFIG["${VM_CONFIG_INDEX}${cs}global${cs}GLOBAL_DEVICE_COUNT"]:-0}"
}

set_global_device_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local count=$1
    VM_CONFIG["${VM_CONFIG_INDEX}${cs}global${cs}GLOBAL_DEVICE_COUNT"]=$count
}

get_device_type_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local type=$1
    echo "${VM_CONFIG["${VM_CONFIG_INDEX}${cs}global${cs}DEVICE_TYPE_COUNTS${cs}$type"]:-0}"
}

set_device_type_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local type=$1
    local count=$2
    VM_CONFIG["${VM_CONFIG_INDEX}${cs}global${cs}DEVICE_TYPE_COUNTS${cs}$type"]=$count
}

get_controller_id() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local type=$1 profile=$2
    local key="$type${cs}$profile"
    echo "${VM_CONFIG["${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}$key"]}"
}

set_controller_id() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local type=$1 profile=$2 id=$3
    local key="$type${cs}$profile"
    VM_CONFIG["${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}$key"]="$id"
    log_debug "Controller registrato: $key -> $id"
}

# Verifica se un valore è presente in un array
array_contains() {
    local value="$1"
    shift
    local array=("$@")
    for item in "${array[@]}"; do
        [[ "$item" == "$value" ]] && return 0
    done
    return 1
}

get_device_type() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local index=$1
    echo "${VM_CONFIG["$index|type"]}"
}

get_device_profile() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local index=$1
    echo "${VM_CONFIG["$index|profile"]}"
}

# Restituisce il numero totale di dispositivi configurati
get_device_count() {
    local count=0
    for key in "${!VM_CONFIG[@]}"; do
        if [[ "$key" =~ ^[1-9][0-9]*\| ]]; then
            ((count++))
        fi
    done
    echo $count
}

# Registra un parametro nella configurazione globale
register_device_param() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local index=$1 type=$2 profile=$3 param=$4 value=$5
    local key="$index|$type|$profile|$param"
    VM_CONFIG["$key"]="$value"
    log_debug "Registrato parametro: $key = $value"
}

# Registra i valori di default globali per questo tipo dispositivo
register_global_defaults() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local index=$1 device_type=$2 profile=$3    
    # Per ogni parametro supportato, registra il valore di default globale
    for param in "${VM_DEVICES_PARAMS_SUPPORTED[@]}"; do
        local default_key="$device_type/$DEVICE_PROFILE_TYPE_DEFAULT_NAME/$param"
        if [[ -v VM_DEVICE_TYPE_DEFAULTS["$default_key"] ]]; then
            local value="${VM_DEVICE_TYPE_DEFAULTS[$default_key]}"
            register_device_param "$index" "$device_type" "$profile" "$param" "$value"
            log_debug "Registrato default globale: $param = $value"
        fi
    done
}

# Registra i valori di default per il profilo specifico
register_profile_defaults() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    local index=$1 device_type=$2 profile=$3
    # Per ogni parametro supportato, registra il valore di default per il profilo
    for param in "${VM_DEVICES_PARAMS_SUPPORTED[@]}"; do
        local profile_key="$device_type/$profile/$param"
        if [[ -v VM_DEVICE_TYPE_DEFAULTS["$profile_key"] ]]; then
            local value="${VM_DEVICE_TYPE_DEFAULTS[$profile_key]}"
            register_device_param "$index" "$device_type" "$profile" "$param" "$value"
            log_debug "Registrato default profilo: $param = $value"
        fi
    done
}

# Analizza e registra i parametri di un dispositivo
parse_and_register_device() {
    local params_str=$1
    local index=$2
    
    log_debug "Analisi e registrazione dispositivo #$index"

    # Variabili temporanee per i parametri principali
    local device_type=""
    local device_profile="$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    local has_id=false

    # Estrae tutti i parametri in un array
    declare -a params=()
    IFS=' ' read -ra params <<< "$params_str"

    # Processa ogni parametro
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            
            case "$key" in
                "type") 
                    device_type="$value"
                    ;;
                "profile")
                    device_profile="$value"
                    ;;
                "id")
                    has_id=true
                    ;;
                *)
                    # Controlla se il parametro è supportato
                    if ! array_contains "$key" "${VM_DEVICES_PROFILES_SUPPORTED[@]}" \
                        && ! array_contains "$key" "${VM_DEVICES_TYPES_SUPPORTED[@]}" \
                        && ! array_contains "$key" "${VM_DEVICES_PARAMS_SUPPORTED[@]}"; then
                        die "parse_and_register_device: Il parametro \"$key\" non è supportato"
                    fi
                    ;;
            esac
        fi
    done

    # Validazione parametro 'type' obbligatorio
    [[ -z "$device_type" ]] && die "Dispositivo #$index: parametro 'type' mancante"
    VM_CONFIG["$index|type"]="$device_type"

    # Validazione profilo
    if ! array_contains "$device_profile" "${VM_DEVICES_PROFILES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: profilo '$device_profile' non supportato"
    fi
    VM_CONFIG["$index|profile"]="$device_profile"

    # Validazione tipo dispositivo
    if ! array_contains "$device_type" "${VM_DEVICES_TYPES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: tipo '$device_type' non supportato"
    fi

    # Genera ID univoco se necessario
    if [[ "$has_id" == false ]]; then
        local global_count=$(get_global_device_count)
        global_count=$((global_count + 1))
        set_global_device_count "$global_count"
        
        local type_count=$(get_device_type_count "$device_type")
        type_count=$((type_count + 1))
        set_device_type_count "$device_type" "$type_count"
        
        local device_id="dev_${global_count}_${device_type}_${type_count}"
        register_device_param "$index" "$device_type" "$device_profile" "id" "$device_id"
        log_debug "Generato ID automatico: $device_id"
    fi

    # Registra tutti i parametri con la corretta gerarchia
    # 1. Prima registra i valori di default globali per questo tipo dispositivo
    register_global_defaults "$index" "$device_type" "$device_profile"
    
    # 2. Poi registra i valori di default per il profilo specifico
    register_profile_defaults "$index" "$device_type" "$device_profile"
    
    # 3. Infine registra i parametri specifici del dispositivo (override finale)
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            register_device_param "$index" "$device_type" "$device_profile" "$key" "$value"
            log_debug "Registrato parametro specifico: $key = $value"
        else
            register_device_param "$index" "$device_type" "$device_profile" "$param" "true"
            log_debug "Registrato flag specifico: $param = true"
        fi
    done

    log_debug "Dispositivo #$index registrato: type=$device_type, profile=$device_profile"
}

# Ottieni il valore di un parametro con gerarchia di fallback
get_device_param() {
    local index=$1 param=$2
    
    # Ottieni tipo e profilo
    local device_type=$(get_device_type "$index")
    local device_profile=$(get_device_profile "$index")
    
    # 1. Cerca parametro specifico del dispositivo (massima priorità)
    local specific_key="$index|$device_type|$device_profile|$param"
    if [[ -v VM_CONFIG["$specific_key"] ]]; then
        echo "${VM_CONFIG["$specific_key"]}"
        return 0
    fi
    
    # 2. Cerca default per profilo specifico
    local profile_key="$device_type/$device_profile/$param"
    if [[ -v VM_DEVICE_TYPE_DEFAULTS["$profile_key"] ]]; then
        echo "${VM_DEVICE_TYPE_DEFAULTS["$profile_key"]}"
        return 0
    fi
    
    # 3. Cerca default globale per tipo dispositivo
    local default_key="$device_type/$DEVICE_PROFILE_TYPE_DEFAULT_NAME/$param"
    if [[ -v VM_DEVICE_TYPE_DEFAULTS["$default_key"] ]]; then
        echo "${VM_DEVICE_TYPE_DEFAULTS["$default_key"]}"
        return 0
    fi
    
    die "Parametro obbligatorio mancante: '$param' per dispositivo $device_type"
}

# Costruisce gli argomenti QEMU per tutti i dispositivi
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()

    log_debug "🚀 INIZIO costruzione argomenti dispositivi"
    load_device_modules

    # Inizializza stato globale
    set_global_device_count 0
    for type in "${VM_DEVICES_TYPES_SUPPORTED[@]}"; do
        set_device_type_count "$type" 0
    done

    # Mappa per tracciare i controller creati
    local device_count=${#VM_DEVICES[@]}

    # Fase 1: Registrazione globale
    log_debug "🔍 FASE 1: Registrazione dispositivi ($device_count dispositivi)"
    for ((i=0; i<device_count; i++)); do
        parse_and_register_device "${VM_DEVICES[$i]}" "$((i+1))"
    done
    
    # Fase 2: Creazione controller
    log_debug "🔧 FASE 2: Creazione controller"
    # Mappa per tracciare i controller creati
    declare -A controller_map

    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        
        # Crea SOLO i controller
        if [[ "$device_type" =~ ^($DEVICE_TYPE_SCSI_NAME|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|$DEVICE_TYPE_VIRTIO_NAME)$ ]]; then
            local device_profile=$(get_device_profile "$index")
            local controller_key="${device_type}_${device_profile}"

            if [[ -z "${controller_map[$controller_key]:-}" ]]; then
                log_debug "  Creazione controller key: $controller_key"
                case "$device_type" in
                    $DEVICE_TYPE_SCSI_NAME) scsi_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_SATA_NAME) sata_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_NVME_NAME) nvme_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_VIRTIO_NAME) virtio_create_controller "$index" args_ref ;;
                esac
                controller_map["$controller_key"]=$(get_device_param "$index" "id")
                log_debug "  ID controller: ${controller_map[$controller_key]}"
            else
                log_debug "  Controller $controller_key già creato"
            fi
            
            # Registra l'ID controller per i dispositivi associati
            register_device_param "$index" "$device_type" "$device_profile" "$VM_CONFIG_CONTROLLER_KEY" "${controller_map[$controller_key]}"
        fi
    done

    # DEBUG: Visualizzazione struttura completa ordinata per indice
    if [[ "$SCRIPT_LOG_LEVEL" == "debug" ]]; then
        log_debug "=== STRUTTURA COMPLETA CONFIGURAZIONE (ordinata) ==="
        # Ordina le chiavi numericamente per indice dispositivo
        for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort -t'|' -k1n); do
            log_debug "  $key = ${VM_CONFIG[$key]}"
        done
    fi


    # Fase 3: Collegamento dispositivi
    log_debug "🔌 FASE 3: Collegamento dispositivi"
    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_profile=$(get_device_profile "$index")
        
        log_debug "  Collegamento dispositivo #$index: type=$device_type, profile=$device_profile"

        # Instradamento alla funzione specifica
        case "$device_type" in
            $DEVICE_TYPE_OVMFCODE_NAME) ovmfcode_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_OVMFVARS_NAME) ovmfvars_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_SCSI_NAME) scsi_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_SATA_NAME) sata_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_NVME_NAME) nvme_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_VIRTIO_NAME) virtio_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_IDE_NAME) ide_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_CDROM_NAME) cdrom_attach_device "$index" args_ref ;;
            *) die "Tipo dispositivo non supportato: $device_type" ;;
        esac
        
        log_debug "  Dispositivo collegato: $(get_device_param "$index" "id")"
    done

    log_debug "✅ FINE costruzione argomenti dispositivi"
}

# Funzione per verificare se un file esiste
device_file_exists() {
    local file=$1
    [[ -f "$file" ]] && return 0 || return 1
}

# Funzione per verificare se un file è scrivibile
device_file_writable() {
    local file=$1
    [[ -w "$file" ]] && return 0 || return 1
}