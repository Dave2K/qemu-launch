#!/bin/bash
# File: modules/vm_config.sh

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

# Controlla se il tipo è presente nel gruppo dei tipi supportati
device_type_is_supported() {
    local type="$1"
    array_contains "$type" "${VM_DEVICE_TYPES_SUPPORTED[@]}"
}
# Controlla se il profile è presente nel gruppo dei profili supportati
device_profile_is_supported() {
    local profile="$1"
    array_contains "$profile" "${VM_DEVICE_PROFILES_SUPPORTED[@]}"
}

# Imposta un valore in VM_CONFIG con chiave formattata
set_vm_config() {
    local key="$1"
    local value="$2"
    VM_CONFIG["$key"]="$value"
}

# Recupera un valore da VM_CONFIG
get_vm_config() {
    local key="$1"
    echo "${VM_CONFIG[$key]-}"
}

# construisce la chiave inizale + il carattere separatore
build_config_keycs(){
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    printf "%02d%s%s%s" "$((10#$index))" "$cs" "$VM_CONFIG_FAMILY_KEY" "$cs"
}

# Gestione param config
build_config_param_key() {
    local index=$1 param=$2 
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_config_keycs "${index}")
    echo "${keybase}${param}"
}
get_config_param() {
    local index=$1 param=$2 optional=${3:-false}
    local key
    key=$(build_config_param_key "$index" "$param")
    local value=$(get_vm_config "$key")
     [[ -n "$value" ]] && { echo "$value"; return; }
    # Se opzionale, restituisci stringa vuota (cioè "null" semantico in Bash)
    if [[ "$optional" == true ]]; then
        echo ""
        return
    fi

    log_error "Parametro obbligatorio mancante: '$param' per #$index"
    die
}
set_config_param() {
    local index=$1 param=$2 value=$3
    local key
    key=$(build_config_param_key "$index" "$param")
    set_vm_config "$key" "$value"
}

# Gestione tipo elemento
build_config_type_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_config_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_TYPE_NAME}"
}
get_config_type() {
    local index=$1
    local key=$(build_config_type_key "$index")
    get_vm_config "$key"
}
set_config_type() {
    local index=$1 device_type_value=$2
    local key=$(build_config_type_key "$index")
    set_vm_config "$key" "$device_type_value"
}

# Gestione profilo elemento
build_config_profile_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_config_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_PROFILE_NAME}"
}
get_config_profile() {
    local index=$1
    local key=$(build_config_profile_key "$index")
    get_vm_config "$key"
}
set_config_profile() {
    local index=$1 device_type_value=$2
    local key=$(build_config_profile_key "$index")
    set_vm_config "$key" "$device_type_value"
}

# Restituisce il numero totale di elementi
get_config_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local -A seen=()
    for key in "${!VM_CONFIG[@]}"; do
        if [[ "$key" =~ ^0*([0-9]+)${cs} ]]; then
            seen["$((10#${BASH_REMATCH[1]}))"]=1
        fi
    done
    echo "${#seen[@]}"
}

# Aggiunge un elemento in VM_CONFIG settando type e profile
add_config() {
    local -n index_ref=$1
    local device_type=$2
    local device_profile=$3
    local config_count=$(get_config_count)    
    
    index_ref=$(printf "%02d" $((config_count + 1)))

    set_config_type "${index_ref}" "${device_type}"
    set_config_profile "${index_ref}" "${device_profile}"
}

# Registra i valori di default per il profilo specifico
register_params_from_profile() {
    local index=$1 device_type=$2 profile=$3

    local prefix="$device_type/$profile/"

    for key in "${!VM_DEVICE_TYPE_DEFAULTS[@]}"; do
        if [[ "$key" == "$prefix"* ]]; then
            local param="${key#$prefix}"
            local value="${VM_DEVICE_TYPE_DEFAULTS[$key]}"
            # log_trace "SET index:$index param:$param value:$value"
            set_config_param "$index" "$param" "$value"

            # local get_value
            # get_value=$(get_config_param "$index" "$param")
            # log_trace "GET index:$index param:$param get_value:$get_value"
        fi
    done
}


# Analizza e registra i parametri di un dispositivo
parse_and_register_config() {
    local params_str=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local has_id=false
    
    # Variabili temporanee per i parametri principali
    local config_type=""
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
            log_trace "parsing key=$key value: $value"
        else
            key="$param"
            value=""
            log_trace "parsing solo key=$key"
        fi

        case "$key" in
            "type") 
                config_type="$value"                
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
    if [[ -z "$config_type" ]]; then
        log_error "Parametro '$DEVICE_PARAM_TYPE_NAME' mancante"
        die
    fi
    if ! device_type_is_supported "$config_type"; then
        log_error "Tipo '$config_type' non supportato"
        die
    fi

    # Validazione profilo
    if [[ -n "$device_profile" ]] && ! device_profile_is_supported "$device_profile"; then
        log_error "profilo: '$device_profile' non supportato"
        die
    fi
    # Se vuoto assegna il valore di default
    if [[ -z "$device_profile" ]]; then
        device_profile=$DEVICE_PROFILE_TYPE_DEFAULT_NAME
    fi    
    # Aggiunge un dispositivo e inserisce type e profile
    local index
    add_config index "$config_type" "$device_profile" 

    # Possiamo accedere direttamente ai valori
    log_trace "Elemento #$index registrato: type=$config_type, profile=$device_profile"
    
    # Registra tutti i parametri con la corretta gerarchia
    log_trace "Settaggio dispositivo #$index dal profilo: $DEVICE_PROFILE_TYPE_DEFAULT_NAME" 
    register_params_from_profile "$index" "$config_type" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    # if [[ "$device_profile" != "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" ]]; then
    #     log_trace "Settaggio dispositivo #$index dal profilo: $device_profile" 
    #     register_params_from_profile "$index" "$config_type" "$device_profile"
    # fi
    if [[ "$device_profile" != "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" ]]; then
        # Verifica se il profilo esiste per questo tipo di dispositivo
        local profile_exists=false
        local profile_prefix="$config_type/$device_profile/"
        
        for key in "${!VM_DEVICE_TYPE_DEFAULTS[@]}"; do
            if [[ "$key" == "$profile_prefix"* ]]; then
                profile_exists=true
                break
            fi
        done

        if ! $profile_exists; then
            log_error "Profilo '$device_profile' non trovato per il tipo '$config_type'"
            die
        fi

        log_trace "Settaggio dispositivo #$index dal profilo: $device_profile" 
        register_params_from_profile "$index" "$config_type" "$device_profile"
    fi

    # Registra parametri specifici del dispositivo
    for param in "${params[@]}"; do
        if [[ "$param" == *=* ]]; then
            local key="${param%%=*}"
            local value="${param#*=}"
            set_config_param "$index" "$key" "$value"
            log_trace "Registrato parametro/valore : $key = $value"
        else
            # Se il parametro non ha un valore, lo registriamo come true
            # DA RIVEDERE: è corretto? forse è meglio customizzare il comportamento
            set_config_param "$index" "$param" "true"
            log_trace "Registrato parametro con valore true: $param"
        fi
    done

    log_debug "Dispositivo #$index registrato: type=$config_type, profile=$device_profile"
}

build_vmconfig() {
    log_operation "Inizio parsing VM_DEVICE_REQUESTED e registrazione in VM_CONFIG"

    log_trace ""
    log_trace "=== VM_DEVICE_REQUESTED"
    log_trace ""
    log_array_vm VM_DEVICE_REQUESTED
    log_trace ""

    local requested_count=${#VM_DEVICE_REQUESTED[@]}
    for ((index_requested=0; index_requested<requested_count; index_requested++)); do
        parse_and_register_config "${VM_DEVICE_REQUESTED[$index_requested]}"
    done

    log_trace ""
    log_trace "=== Parsing VM_DEVICE_REQUESTED completato, risultati array VM_CONFIG ==="
    log_trace ""
    log_array_vm VM_CONFIG
    log_trace ""

    log_success "Completato parsing VM_DEVICE_REQUESTED e registrazione in VM_CONFIG"    
}
