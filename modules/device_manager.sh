#!/bin/bash
# File: modules/device_manager.sh
# Sistema avanzato di gestione dispositivi con struttura dati gerarchica
# Utilizza VM_CONFIG per memorizzare i parametri con chiavi nel formato: index::type::profile::param

# Carica i moduli per la gestione specifica dei dispositivi
load_device_modules() {
    local devices_dir="${BASH_SOURCE%/*}/device"
    
    for module in "$devices_dir"/*.sh; do
        [[ -f "$module" ]] || continue
        source "$module"
        log_trace "Caricato modulo dispositivo: $(basename "$module")"
    done
}

# Registra un parametro nella configurazione globale
register_device_param() {
    local index=$1 type=$2 profile=$3 param=$4 value=$5
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local key="${index}${cs}${type}${cs}${profile}${cs}${param}"
    set_vm_config "$key" "$value"
    log_trace "Registrato parametro: $key = $value"
}

# Registra i valori di default globali per questo tipo dispositivo
register_global_defaults() {
    local index=$1 device_type=$2 profile=$3
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    
    for param in "${VM_DEVICES_PARAMS_SUPPORTED[@]}"; do
        local default_key="$device_type/$DEVICE_PROFILE_TYPE_DEFAULT_NAME/$param"
        if [[ -v VM_DEVICE_TYPE_DEFAULTS["$default_key"] ]]; then
            local value="${VM_DEVICE_TYPE_DEFAULTS[$default_key]}"
            register_device_param "$index" "$device_type" "$profile" "$param" "$value"
            log_trace "Registrato default globale: $param = $value"
        fi
    done
}

# Registra i valori di default per il profilo specifico
register_profile_defaults() {
    local index=$1 device_type=$2 profile=$3
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    
    for param in "${VM_DEVICES_PARAMS_SUPPORTED[@]}"; do
        local profile_key="$device_type/$profile/$param"
        if [[ -v VM_DEVICE_TYPE_DEFAULTS["$profile_key"] ]]; then
            local value="${VM_DEVICE_TYPE_DEFAULTS[$profile_key]}"
            register_device_param "$index" "$device_type" "$profile" "$param" "$value"
            log_trace "Registrato default profilo: $param = $value"
        fi
    done
}

# Analizza e registra i parametri di un dispositivo
parse_and_register_device() {
    local params_str=$1
    local index=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    
    log_trace "Analisi e registrazione dispositivo #$index"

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
    set_device_type "$index" "$device_type"

    # Validazione profilo
    if ! array_contains "$device_profile" "${VM_DEVICES_PROFILES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: profilo '$device_profile' non supportato"
    fi
    set_device_profile "$index" "$device_profile"

     # Validazione tipo dispositivo
    if ! array_contains "$device_type" "${VM_DEVICES_TYPES_SUPPORTED[@]}"; then
        die "Dispositivo #$index: tipo '$device_type' non supportato"
    fi

    # Genera ID univoco se necessario
    if [[ "$has_id" == false ]]; then
        # Ottieni conteggi PRIMA di registrare il dispositivo corrente
        global_count=$(get_device_count)
        type_count=$(get_device_count_by_type "$device_type")
        
        # Incrementa contatori per il nuovo dispositivo
        # global_count=$((global_count + 1))
        # type_count=$((type_count + 1))

        local device_id="dev_${global_count}_${device_type}_${type_count}"
        log_trace "Generato ID automatico: $device_id"
    fi

    set_device_type "$index" "$device_type"
    set_device_profile "$index" "$device_profile"

    if [[ "$has_id" == false ]]; then
        register_device_param "$index" "$device_type" "$device_profile" "id" "$device_id"
    fi

    # Registra tutti i parametri con la corretta gerarchia
    register_global_defaults "$index" "$device_type" "$device_profile"
    register_profile_defaults "$index" "$device_type" "$device_profile"
    
    # Registra parametri specifici del dispositivo
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            register_device_param "$index" "$device_type" "$device_profile" "$key" "$value"
            log_trace "Registrato parametro specifico: $key = $value"
        else
            register_device_param "$index" "$device_type" "$device_profile" "$param" "true"
            log_trace "Registrato flag specifico: $param = true"
        fi
    done

    log_debug "Dispositivo #$index registrato: type=$device_type, profile=$device_profile"
}

# Ottieni il valore di un parametro con gerarchia di fallback
# get_device_param() {
#     local index=$1 param=$2
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
    
#     # Ottieni tipo e profilo
#     local device_type=$(get_device_type "$index")
#     local device_profile=$(get_device_profile "$index")
    
#     # Cerca in ordine di priorità:
#     # 1. Parametro specifico del dispositivo
#     local specific_key="${index}${cs}${device_type}${cs}${device_profile}${cs}${param}"
#     local value=$(get_vm_config "$specific_key")
#     [[ -n "$value" ]] && { echo "$value"; return; }
    
#     # 2. Default per profilo specifico
#     local profile_key="${device_type}/${device_profile}/${param}"
#     value="${VM_DEVICE_TYPE_DEFAULTS[$profile_key]-}"
#     [[ -n "$value" ]] && { echo "$value"; return; }
    
#     # 3. Default globale per tipo dispositivo
#     local default_key="${device_type}/${DEVICE_PROFILE_TYPE_DEFAULT_NAME}/${param}"
#     value="${VM_DEVICE_TYPE_DEFAULTS[$default_key]-}"
#     [[ -n "$value" ]] && { echo "$value"; return; }
    
#     die "get_device_param :: Parametro obbligatorio mancante: '$param' per dispositivo $device_type"
# }
get_device_param() {
    local index=$1 param=$2 optional=${3:-false}
    local cs=$VM_CONFIG_CHAR_SEPARATOR

    # Ottieni tipo e profilo
    local device_type=$(get_device_type "$index")
    local device_profile=$(get_device_profile "$index")

    # 1. Parametro specifico del dispositivo
    local specific_key="${index}${cs}${device_type}${cs}${device_profile}${cs}${param}"
    local value=$(get_vm_config "$specific_key")
    [[ -n "$value" ]] && { echo "$value"; return; }

    # 2. Default per profilo specifico
    local profile_key="${device_type}/${device_profile}/${param}"
    value="${VM_DEVICE_TYPE_DEFAULTS[$profile_key]-}"
    [[ -n "$value" ]] && { echo "$value"; return; }

    # 3. Default globale per tipo dispositivo
    local default_key="${device_type}/${DEVICE_PROFILE_TYPE_DEFAULT_NAME}/${param}"
    value="${VM_DEVICE_TYPE_DEFAULTS[$default_key]-}"
    [[ -n "$value" ]] && { echo "$value"; return; }

    # Se opzionale, restituisci stringa vuota (cioè "null" semantico in Bash)
    if [[ "$optional" == true ]]; then
        echo ""
        return
    fi

    die "get_device_param :: Parametro obbligatorio mancante: '$param' per dispositivo $device_type"
}

# Costruisce gli argomenti QEMU per tutti i dispositivi
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()

    log_debug "🚀 INIZIO costruzione argomenti dispositivi"
    load_device_modules

    # # Inizializza stato globale
    # # set_global_device_count 0
    # for type in "${VM_DEVICES_TYPES_SUPPORTED[@]}"; do
    #     set_device_type_count "$type" 0
    # done

    # Mappa per tracciare i controller creati
    local device_count=${#VM_DEVICES[@]}

    # Fase 1: Registrazione globale
    log_debug "🔍 FASE 1: Registrazione dispositivi ($device_count dispositivi)"
    for ((i=0; i<device_count; i++)); do
        parse_and_register_device "${VM_DEVICES[$i]}" "$((i+1))"
    done

    log_trace ""
    log_trace "=== STRUTTURA COMPLETA CONFIGURAZIONE FASE 1 (ordinata) ==="
    for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort); do
        log_trace "  $key = ${VM_CONFIG[$key]}"
    done

    # Fase 2: Creazione controller
    log_debug "🔧 FASE 2: Creazione controller"

    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_profile=$(get_device_profile "$index")
        
        # Processa solo i dispositivi controller
        if [[ "$device_type" =~ ^($DEVICE_TYPE_SCSI_NAME|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|$DEVICE_TYPE_VIRTIO_NAME)$ ]]; then
            # Controlla se il controller è già stato creato
            local existing_id=$(get_controller_id "$device_type" "$device_profile")
            if [[ -n "$existing_id" ]]; then
                log_debug "  Controller già creato: $device_type/$device_profile ($existing_id)"
                # Collega il dispositivo al controller esistente
                register_device_param "$index" "$device_type" "$device_profile" "$VM_CONFIG_CONTROLLER_KEY" "$existing_id"
            else
                log_debug "  Creazione nuovo controller: $device_type/$device_profile"
                
                # Genera SOLO ID controller (non modificare device_id)
                local base_id="${VM_CONTROLLER_BASE_IDS[$device_type]}"
                [[ -z "$base_id" ]] && base_id="${VM_CONFIG_CONTROLLER_ID}_$device_type"
                local controller_id="${base_id}_${device_profile}"
                
                # Recupera l'ID dispositivo GIÀ ESISTENTE dalla fase 1
                local device_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
                
                # Registra SOLO il controller_id
                set_controller_id "$device_type" "$device_profile" "$controller_id"
                register_device_param "$index" "$device_type" "$device_profile" "$VM_CONFIG_CONTROLLER_KEY" "$controller_id"
                log_debug "  ID controller: $controller_id"
                log_debug "  ID dispositivo (fase1): $device_id"

                # Crea il controller utilizzando device_id
                case "$device_type" in
                    $DEVICE_TYPE_SCSI_NAME) scsi_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_SATA_NAME) sata_create_controller "$index" args_ref ;;
                    $DEVICE_TYPE_NVME_NAME) nvme_create_controller "$index" args_ref ;;
                esac
            fi
        fi
    done

    log_trace ""
    log_trace "=== STRUTTURA COMPLETA CONFIGURAZIONE FASE 2 (ordinata) ==="
    for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort); do
        log_trace "  $key = ${VM_CONFIG[$key]}"
    done

    # Fase 3: Collegamento dispositivi
    log_debug "🔌 FASE 3: Collegamento dispositivi"
    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_profile=$(get_device_profile "$index")
        
        log_debug "Collegamento dispositivo #$index: type=$device_type, profile=$device_profile"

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

    log_debug ""
    log_debug "Dispositivi collegati: $(get_device_count)"
    for dtype in "${VM_DEVICES_TYPES_SUPPORTED[@]}"; do
        local count
        count=$(get_device_count_by_type "$dtype")
        log_debug "  $dtype: $count"
    done

    log_debug "✅ FINE costruzione argomenti dispositivi"
}

