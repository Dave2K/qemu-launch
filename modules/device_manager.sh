#!/bin/bash
# File: modules/device_manager.sh
# Sistema avanzato di gestione dispositivi con struttura dati gerarchica
# Utilizza VM_CONFIG per memorizzare i parametri con chiavi nel formato: index|type|profile|param

# Contatori per generare ID univoci
declare -gA DEVICE_TYPE_COUNTS=()
declare -gi GLOBAL_DEVICE_COUNT=0

# Carica i moduli per la gestione specifica dei dispositivi
load_device_modules() {
    local devices_dir="${BASH_SOURCE%/*}/device"
    
    for module in "$devices_dir"/*.sh; do
        [[ -f "$module" ]] || continue
        source "$module"
        log_debug "Caricato modulo dispositivo: $(basename "$module")"
    done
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

# Restituisce il numero totale di dispositivi configurati
get_device_count() {
    echo "${#VM_DEVICES[@]}"
}

# Restituisce il tipo di un dispositivo specifico
get_device_type() {
    local index=$1
    echo "${VM_CONFIG["$index|type"]}"
}

# Restituisce il profilo di un dispositivo specifico
get_device_profile() {
    local index=$1
    echo "${VM_CONFIG["$index|profile"]}"
}

# Registra un parametro nella configurazione globale
register_device_param() {
    local index=$1 type=$2 profile=$3 param=$4 value=$5
    local key="$index|$type|$profile|$param"
    VM_CONFIG["$key"]="$value"
    log_debug "Registrato parametro: $key = $value"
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
    # if ! array_contains "$key" "${VM_DEVICES_PROFILES_SUPPORTED[@]}"; then 
    #     die "parse_and_register_device: Il parametro \"$key\" non è supportato"
    # fi
    VM_CONFIG["$index|profile"]="$device_profile"

    # Genera ID univoco se necessario
    if [[ "$has_id" == false ]]; then
        GLOBAL_DEVICE_COUNT=$((GLOBAL_DEVICE_COUNT + 1))
        local type_count=${DEVICE_TYPE_COUNTS[$device_type]:-0}
        type_count=$((type_count + 1))
        DEVICE_TYPE_COUNTS[$device_type]=$type_count
        
        local device_id="dev_${GLOBAL_DEVICE_COUNT}_${device_type}_${type_count}"
        register_device_param "$index" "$device_type" "$device_profile" "id" "$device_id"
        log_debug "Generato ID automatico: $device_id"
    fi

    # Registra tutti i parametri
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            register_device_param "$index" "$device_type" "$device_profile" "$key" "$value"
        else
            register_device_param "$index" "$device_type" "$device_profile" "$param" "true"
        fi
    done

    log_debug "Validazione dispositivo: $index"
    validate_device "$index"
    
    log_debug "Dispositivo #$index registrato: type=$device_type, profile=$device_profile"
}

# Ottieni il valore di un parametro con gerarchia di fallback
get_device_param() {
    local index=$1 param=$2
    
    # Ottieni tipo e profilo
    local device_type=$(get_device_type "$index")
    local device_profile=$(get_device_profile "$index")
    
    # 1. Cerca parametro specifico del dispositivo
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
    
    die "get_device_param:Parametro obbligatorio mancante: '$param' per dispositivo $device_type"
}

# Validazione completa di un dispositivo
validate_device() {
    local index=$1
    log_debug "Validazione dispositivo #$index"

    # Ottieni tipo e profilo
    local device_type=$(get_device_type "$index")
    local device_profile=$(get_device_profile "$index")
    
    # Validazione tipo
    if ! array_contains "$device_type" "${VM_DEVICES_TYPES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: tipo '$device_type' non supportato"
    fi

    # Validazione profilo
    if ! array_contains "$device_profile" "${VM_DEVICES_PROFILES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: profilo '$device_profile' non supportato"
    fi

    # Validazione specifica per tipo
    case "$device_type" in
        $DEVICE_TYPE_OVMFCODE_NAME|$DEVICE_TYPE_OVMFVARS_NAME)
            [[ -z "$(get_device_param "$index" "file")" ]] && 
                die "Dispositivo #$index: parametro 'file' obbligatorio per $device_type"
            ;;
        *)
            [[ -z "$(get_device_param "$index" "file")" ]] && 
                die "Dispositivo #$index: parametro 'file' obbligatorio per $device_type"
            ;;
    esac

    log_debug "Dispositivo #$index validato con successo"
}

# Costruisce gli argomenti QEMU per tutti i dispositivi
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()

    log_debug "🚀 INIZIO costruzione argomenti dispositivi"
    load_device_modules

    # Reset contatori globali
    DEVICE_TYPE_COUNTS=()
    GLOBAL_DEVICE_COUNT=0

    # Mappa per tracciare i controller creati
    declare -A created_controllers
    local device_count=$(get_device_count)

    # Fase 1: Registrazione globale
    log_debug "🔍 FASE 1: Registrazione dispositivi ($device_count dispositivi)"
    for ((index=0; index<device_count; index++)); do
        parse_and_register_device "${VM_DEVICES[$index]}" "$index"
    done
    
    # DEBUG: Visualizzazione struttura completa
    if [[ "$SCRIPT_LOG_LEVEL" == "debug" ]]; then
        log_debug "=== STRUTTURA COMPLETA CONFIGURAZIONE ==="
        for key in "${!VM_CONFIG[@]}"; do
        # for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort -t'|' -k1n -k2 -k3 -k4); do
            log_debug "  $key = ${VM_CONFIG[$key]}"
        done
    fi

    # # Fase 2: Validazione globale
    # log_debug "🔍 FASE 2: Validazione dispositivi"
    # for ((index=0; index<device_count; index++)); do
    #     validate_device "$index"
    # done

    # Fase 3: Creazione controller
    log_debug "🔧 FASE 3: Creazione controller"
    for ((index=0; index<device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_profile=$(get_device_profile "$index")
        local controller_key="${device_type}_${device_profile}"

        # Gestione controller
        if [[ "$device_type" =~ ^($DEVICE_TYPE_SCSI_NAME|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|$DEVICE_TYPE_VIRTIO_NAME)$ ]]; then
            if [[ -v created_controllers["$controller_key"] ]]; then
                log_debug "  Controller $controller_key già creato"
            else
                log_debug "  Creazione controller $controller_key"
                case "$device_type" in
                    $DEVICE_TYPE_SCSI_NAME) scsi_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_SATA_NAME) sata_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_NVME_NAME) nvme_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_VIRTIO_NAME) virtio_create_controller "$index" args_ref ;;
                esac
                created_controllers["$controller_key"]=1
            fi
        fi
    done

    # Fase 4: Collegamento dispositivi
    log_debug "🔌 FASE 4: Collegamento dispositivi"
    for ((index=0; index<device_count; index++)); do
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
    log_debug "Totale dispositivi elaborati: $device_count"
    log_debug "Totale argomenti generati: ${#args_ref[@]}"
}
