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

build_device_keycs(){
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    echo "${index}${cs}${VM_CONFIG_FAMILY_KEY}${cs}"
}

# Gestione id dispositivo
build_device_param_key() {
    local index=$1 param=$2 
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${param}"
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

# Gestione tipo dispositivo
build_device_type_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_TYPE_NAME}"
}
get_device_type() {
    local index=$1
    local key=$(build_device_type_key "$index")
    get_vm_config "$key"
}
set_device_type() {
    local index=$1 device_type_value=$2
    local key=$(build_device_type_key "$index")
    set_vm_config "$key" "$device_type_value"
}

# Gestione id dispositivo (CORRETTA)
build_device_id_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_ID_NAME}"
}
get_device_id() {
    local index=$1
    local key=$(build_device_id_key "$index")
    echo $(get_vm_config "$key")
}
set_device_id() {
    local index=$1 device_id_value=$2
    local key=$(build_device_id_key "$index")
    set_vm_config "$key" "$device_id_value"
}

# Gestione profilo dispositivo
build_device_profile_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_PROFILE_NAME}"
}
get_device_profile() {
    local index=$1
    local key=$(build_device_profile_key "$index")
    get_vm_config "$key"
}
set_device_profile() {
    local index=$1 profile_value=$2
    local key=$(build_device_profile_key "$index")
    set_vm_config "$key" "$profile_value"
}

# Gestione collegamento controller al dispositivo
build_device_controller_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_CONTROLLERID_NAME}"
}

# Recupera l'id della base del controller
get_controller_base_id() {
    local type=$1
    echo "${VM_CONTROLLER_BASE_IDS[$type]-}"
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

# Genera un ID dispositivo univoco basato su tipo e conteggi attuali
add_device() {
    local device_type=$1
    local -n __index_ref=$2
    local autogenerate=$3

    # log_trace "autogenerate: $autogenerate"

    local global_count=$(get_device_count)
    local type_count=$(get_device_count_by_type "$device_type")
    
    __index_ref=$((global_count + 1))
    type_count=$((type_count + 1))

    if [[ "$autogenerate" == "true" ]]; then
        local device_id="dev_${__index_ref}_${device_type}_${type_count}"
        set_device_id "${__index_ref}" "${device_id}"
    fi

    set_device_type "${__index_ref}" "${device_type}"
}

add_controller() {
    local -n index=$1
    local autogenerate=$2
    add_device "$DEVICE_TYPE_CONTROLLER_NAME" index "$autogenerate"
}
generate_controller_id(){
    local device_type=$1
    local device_profile=$2
    local base_id=$(get_controller_base_id "$device_type")
    [[ -z "$base_id" ]] && base_id="${VM_CONFIG_CONTROLLER_ID}_$device_type"
    echo "${base_id}_${device_profile}"
}

get_controller_id()
{
    local index=$1
    local id=$2
    get_device_id "$index" "$id"
}
set_controller_id()
{
    local index=$1
    local id=$2
    set_device_id "$index" "$id"
}

set_device_controllerid(){
    local index=$1
    local controller_id=$2
    set_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
}

#
# DA MODIFICARE
#
# Gestione id controller
# get_controller_id() {
#     local type=$1 profile=$2
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     # local key="${VM_CONFIG_INDEX}${cs}${DEVICE_TYPE_CONTROLLER_NAME}${cs}${type}${cs}${profile}"
#     local key="${DEVICE_TYPE_CONTROLLER_NAME}${cs}${type}${cs}${profile}${cs}id"
#     get_vm_config "$key"
# }
# set_controller_id() {
#     local type=$1 profile=$2 id=$3
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     # local key="${VM_CONFIG_INDEX}${cs}${DEVICE_TYPE_CONTROLLER_NAME}${cs}${type}${cs}${profile}"
#     local key="${DEVICE_TYPE_CONTROLLER_NAME}${cs}${type}${cs}${profile}${cs}id"
#     set_vm_config "$key" "$id"
# }

search_device() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local -A match_filters=()
    local -A matched_indices=()

    # Costruisci mappa dei filtri: key=value
    for pair in "$@"; do
        local key=${pair%%=*}
        local value=${pair#*=}
        match_filters["$key"]="$value"
    done

    # Cerca nei dispositivi
    for config_key in "${!VM_CONFIG[@]}"; do
        if [[ "$config_key" =~ ^([0-9]+)${cs}device${cs}(.+)$ ]]; then
            local index="${BASH_REMATCH[1]}"
            local param="${BASH_REMATCH[2]}"
            local value="${VM_CONFIG[$config_key]}"

            # Se parametro richiesto, memorizza il valore
            if [[ -n "${match_filters[$param]}" && "${match_filters[$param]}" == "$value" ]]; then
                matched_indices["$index"]=$((matched_indices["$index"] + 1))
            fi
        fi
    done

    # Conta i parametri totali richiesti
    local required_count=${#match_filters[@]}

    # Stampa solo gli indici che hanno *tutti* i match richiesti
    for idx in "${!matched_indices[@]}"; do
        if [[ "${matched_indices[$idx]}" -eq "$required_count" ]]; then
            echo "$idx"
        fi
    done
}

device_exists_as_controller_id() {
    local search_id="$1"
    local param_type="${DEVICE_PARAM_TYPE_NAME:-type}"
    local param_id="${DEVICE_PARAM_ID_NAME:-id}"
    local type_value="${DEVICE_TYPE_CONTROLLER_NAME:-controller}"

    mapfile -t matches < <(search_device "$param_type=$type_value" "$param_id=$search_id")

    [[ ${#matches[@]} -gt 0 ]]
}
