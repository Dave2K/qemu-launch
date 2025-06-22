#!/bin/bash
# File: modules/vm_config.sh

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

# Controlla se il tipo è presente nel gruppo dei tipi supportati
device_type_is_supported() {
    local type="$1"
    array_contains "$type" "${VM_DEVICES_TYPES_SUPPORTED[@]}"
}
# Controlla se il profile è presente nel gruppo dei profili supportati
device_profile_is_supported() {
    local profile="$1"
    array_contains "$profile" "${VM_DEVICES_PROFILES_SUPPORTED[@]}"
}

# Gestione tipo dispositivo
build_device_type_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    echo "${index}${cs}${VM_CONFIG_FAMILY_KEY}${cs}${DEVICE_PARAM_TYPE_NAME}"
}
get_device_type() {
    local index=$1
    local key=$(build_device_type_key "$index")
    get_vm_config "$key"
}
set_device_type() {
    local index=$1 device_type=$2
    local key=$(build_device_type_key "$index")
    set_vm_config "$key" "$device_type"
}

# Gestione id dispositivo
build_device_id_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    echo "${index}${cs}${VM_CONFIG_FAMILY_KEY}${cs}${DEVICE_PARAM_ID_NAME}"
}
get_device_id() {
    local index=$1
    local key=$(build_device_id_key "$index")
    get_vm_config "$key"
}
set_device_id() {
    local index=$1 device_type=$2
    local key=$(build_device_id_key "$index")
    set_vm_config "$key" "$device_type"
}


# Gestione profilo dispositivo
build_device_profile_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    echo "${index}${cs}${VM_CONFIG_FAMILY_KEY}${cs}${DEVICE_PARAM_PROFILE_NAME}"
}
get_device_profile() {
    local index=$1
    local key=$(build_device_profile_key "$index")
    get_vm_config "$key"
}
set_device_profile() {
    local index=$1 device_type=$2
    local key=$(build_device_profile_key "$index")
    set_vm_config "$key" "$device_type"
}


# Restituisce il numero totale di dispositivi configurati
get_device_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local -A seen=()
    for key in "${!VM_CONFIG[@]}"; do
        if [[ "$key" =~ ^([1-9][0-9]*)"$cs" ]]; then
            seen["${BASH_REMATCH[1]}"]=1
        fi
    done
    echo "${#seen[@]}"
}

# Restituisce il numero totale di dispositivi configurati in base al tipo
get_device_count_by_type() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local type_filter="$1"
    local -A seen=()

    local regex="^([1-9][0-9]*)${cs}${VM_CONFIG_FAMILY_KEY}${cs}${DEVICE_PARAM_TYPE_NAME}\$"

    for key in "${!VM_CONFIG[@]}"; do
        if [[ "$key" =~ $regex ]]; then
            local id="${BASH_REMATCH[1]}"
            local type="${VM_CONFIG[$key]}"
            [[ "$type" == "$type_filter" ]] && seen["$id"]=1
        fi
    done

    echo "${#seen[@]}"
}





# Gestione id dispositivo
build_device_param_key() {
    local index=$1 param=$2 
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    echo "${index}${cs}${VM_CONFIG_FAMILY_KEY}${cs}${param}"
}
get_device_param() {
    local index=$1 param=$2 optional=${3:-false}
    local key
    key=$(build_device_param_key "$index" "$param")
    local value=$(get_vm_config "$key")
     [[ -n "$value" ]] && { echo "$value"; return; }
    # Se opzionale, restituisci stringa vuota (cioè "null" semantico in Bash)
    if [[ "$optional" == true ]]; then
        echo ""
        return
    fi

    die "get_device_param :: Parametro obbligatorio mancante: '$param' per dispositivo #$index"
}
set_device_param() {
    local index=$1 param=$2 value=$3
    local key
    key=$(build_device_param_key "$index" "$param")
    set_vm_config "$key" "$value"
}

# Ottieni il valore di un parametro con gerarchia di fallback
# get_device_param() {
#     local index=$1 param=$2 optional=${3:-false}
#     local cs=$VM_CONFIG_CHAR_SEPARATOR

#     # Ottieni tipo e profilo
#     local device_type=$(get_device_type "$index")
#     local device_profile=$(get_device_profile "$index")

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

#     # Se opzionale, restituisci stringa vuota (cioè "null" semantico in Bash)
#     if [[ "$optional" == true ]]; then
#         echo ""
#         return
#     fi

#     die "get_device_param :: Parametro obbligatorio mancante: '$param' per dispositivo $device_type"
# }






# Recupera l'ID controller
get_controller_id() {
    local type=$1 profile=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    # local key="${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}"
    local key="${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}${cs}id"
    get_vm_config "$key"
}

# Imposta l'ID controller
set_controller_id() {
    local type=$1 profile=$2 id=$3
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    # local key="${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}"
    local key="${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}${cs}id"
    set_vm_config "$key" "$id"
}



# Imposta il profilo dispositivo per indice
set_device_profile() {
    local index=$1 profile=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    set_vm_config "${index}${cs}profile" "$profile"
}

get_controller_base_id() {
    local type=$1
    echo "${VM_CONTROLLER_BASE_IDS[$type]-}"
}

set_controller_base_id() {
    local type=$1 id=$2
    VM_CONTROLLER_BASE_IDS["$type"]="$id"
}

