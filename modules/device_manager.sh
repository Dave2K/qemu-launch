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

# Registra i valori di default per il profilo specifico
register_params_default_from_profile() {
    local index=$1 device_type=$2 profile=$3
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    
    for param in "${VM_DEVICE_PARAMS_SUPPORTED[@]}"; do
        local profile_key="$device_type/$profile/$param"
        if [[ -v VM_DEVICE_TYPE_DEFAULTS["$profile_key"] ]]; then
            local value="${VM_DEVICE_TYPE_DEFAULTS[$profile_key]}"
            set_device_param "$index" "$param" "$value"
            log_trace "Registrato il default del profilo: '$profile'  $param = $value"
        fi
    done
}

# Analizza e registra i parametri di un dispositivo
parse_and_register_device() {
    local params_str=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local has_id=false
    
    # Variabili temporanee per i parametri principali
    local device_type=""
    local device_profile=""

    # Estrae tutti i parametri in un array
    declare -a params=()
    IFS=' ' read -ra params <<< "$params_str"

    # Processa ogni parametro
    for param in "${params[@]}"; do
        local key value
        if [[ "$param" == *=* ]]; then
            key="${param%%=*}"
            value="${param#*=}"            
            log_trace "key=$key"
            log_trace "value: $value"
        else
            key="$param"
            log_trace "solo key=$key"
        fi

        case "$key" in
            "type") 
                device_type="$value"                
                ;;
            "id") 
                has_id=true                
                ;;
            "profile")
                device_profile="$value"
                ;;
            *)
                # Controlla se il parametro è supportato
                if ! array_contains "$key" "${VM_DEVICE_PROFILES_SUPPORTED[@]}" \
                    && ! array_contains "$key" "${VM_DEVICE_TYPES_SUPPORTED[@]}" \
                    && ! array_contains "$key" "${VM_DEVICE_PARAMS_SUPPORTED[@]}"; then
                    log_error "${FUNCNAME[0]}: Il parametro \"$key\" non è supportato"
                    die
                fi
                ;;
        esac
    
    done

    # Validazione parametro 'type' obbligatorio
    if [[ -z "$device_type" ]]; then
        log_error "Parametro '$DEVICE_PARAM_TYPE_NAME' mancante"
        die
    fi
    if ! device_type_is_supported "$device_type"; then
        log_error "Tipo '$device_type' non supportato"
        die
    fi

    # Validazione profilo
    if [[ -n "$device_profile" ]] && ! device_profile_is_supported "$device_profile"; then
        log_error "$DEVICE_PARAM_PROFILE_NAME: '$device_profile' non supportato"
        die
    fi
    
    # Aggiunge un dispositivo e genera id
    local index
    local generate_id=$( [[ "$has_id" == "true" ]] && echo "false" || echo "true" )
    add_device "$device_type" index "$generate_id"

    # Possiamo accedere direttamente ai valori
    log_trace "Dispositivo #$index registrato: type=$device_type, id=$(get_device_id "$index")"
    
    # Registra tutti i parametri con la corretta gerarchia
    register_params_default_from_profile "$index" "$device_type" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    log_trace "lettura :: device_profile:$device_profile :: default::$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    if [[ -n "$device_profile" && "$device_profile" != "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" ]]; then
        log_trace "Settaggio dispositivo #$index dal profilo: $device_profile" 
        register_params_default_from_profile "$index" "$device_type" "$device_profile"
    else
        log_trace "Settaggio dispositivo #$index settaggio automatico profilo default" 
        set_device_profile "$index" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    fi

    # Registra parametri specifici del dispositivo
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            set_device_param "$index" "$key" "$value"
            log_trace "Registrato parametro specifico: $key = $value"
        else
            set_device_param "$index" "$param" "true"
            log_trace "Registrato flag specifico: $param = true"
        fi
    done

    log_debug "Dispositivo #$index registrato: type=$device_type, profile=$device_profile"
}

# Costruisce gli argomenti QEMU per tutti i dispositivi
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()

    log_debug "🚀 INIZIO costruzione argomenti dispositivi"
    load_device_modules

    # Mappa per tracciare i controller creati
    local device_count=${#VM_DEVICE_REQUESTED[@]}

    # Fase 1: Registrazione globale
    log_debug "🔍 FASE 1: Registrazione dispositivi ($device_count dispositivi)"
    for ((i=0; i<device_count; i++)); do
        parse_and_register_device "${VM_DEVICE_REQUESTED[$i]}"
    done

    log_trace ""
    log_trace "=== PARSING COMPLETATO ==="
    last_prefix=""
    for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort); do
        current_prefix="${key%%::*}"
        if [[ "$current_prefix" != "$last_prefix" ]]; then
            log_trace ""
            last_prefix="$current_prefix"
        fi
        log_trace "  $key = ${VM_CONFIG[$key]}"
    done

    # Fase 2: Creazione controller
    log_debug "🔧 FASE 2: Creazione controller"

    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        log_trace "device_type: $device_type"
        local device_profile=$(get_device_profile "$index")
        log_trace "device_profile: $device_profile"
        
        # Processa solo i dispositivi controller
        if [[ "$device_type" =~ ^($DEVICE_TYPE_SCSI_NAME|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|$DEVICE_TYPE_VIRTIO_NAME)$ ]]; then
            # Controlla se il controller è già stato creato
            local controller_id=$(generate_controller_id "$device_type" "$device_profile")
            log_trace "Verifico presenza controller id: $controller_id"
            # local existing_id=$(device_exists_as_controller_id "$controller_id")   
            # log_trace "existing_id: $existing_id  $device_type $device_profile"         
            # if [[ -n "$existing_id" ]]; then
            if device_exists_as_controller_id "$controller_id"; then
                log_debug "  Controller già creato: $device_type/$device_profile ($existing_id)"
                # Collega il dispositivo al controller esistente
                # set_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME" "$existing_id"
                set_device_controllerid "$index" "$controller_id"
            else
                log_debug "  Creazione nuovo controller: $controller_id"
                local device_id=$(get_device_id "$index")

                local ctrl_index
                add_controller ctrl_index "false"
                set_controller_id "$ctrl_index" "$controller_id"
                # set_device_id $ctrl_index "$controller_id"
                
                # set_controller_id "$device_type" "$device_profile" "$controller_id"

                set_device_controllerid "$index" "$controller_id"
                # set_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"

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

    log_debug ""
    log_debug "=== CONFIGURAZIONE CONTROLLER COMPLETATA ==="
    last_prefix=""
    for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort); do
        current_prefix="${key%%::*}"
        if [[ "$current_prefix" != "$last_prefix" ]]; then
            log_debug ""
            last_prefix="$current_prefix"
        fi
        log_debug "  $key = ${VM_CONFIG[$key]}"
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
            $DEVICE_TYPE_IDECD_NAME) cdrom_attach_device "$index" args_ref ;;
            *) 
                log_error "Tipo dispositivo non supportato: $device_type"
                die
                 ;;
        esac
        
        log_debug "  Dispositivo collegato: $(get_device_param "$index" "id")"
    done

    log_debug ""
    log_debug "=== CONFIGURAZIONE COMPLETATA ==="
    last_prefix=""
    for key in $(printf '%s\n' "${!VM_CONFIG[@]}" | sort); do
        current_prefix="${key%%::*}"
        if [[ "$current_prefix" != "$last_prefix" ]]; then
            log_debug ""
            last_prefix="$current_prefix"
        fi
        log_debug "  $key = ${VM_CONFIG[$key]}"
    done

    log_debug "✅ FINE costruzione argomenti dispositivi"
}

