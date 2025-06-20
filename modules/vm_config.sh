#!/bin/bash
# File: modules/vm_config.sh

# ========================================================================================
# FUNZIONI HELPER PER ACCESSO A VM_CONFIG
# ========================================================================================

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

# # Recupera il conteggio globale dei dispositivi
# get_global_device_count() {
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     get_vm_config "${VM_CONFIG_INDEX}${cs}devices{cs}all" | default 0
# }

# # Imposta il conteggio globale dei dispositivi
# set_global_device_count() {
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     set_vm_config "${VM_CONFIG_INDEX}${cs}devices${cs}all" "$1"
# }

# Recupera il conteggio per tipo dispositivo
# get_device_type_count() {
#     local type=$1
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     get_vm_config "${VM_CONFIG_INDEX}${cs}devices${cs}${type}" | default 0
# }

# # Imposta il conteggio per tipo dispositivo
# set_device_type_count() {
#     local type=$1
#     local count=$2
#     local cs=$VM_CONFIG_CHAR_SEPARATOR
#     set_vm_config "${VM_CONFIG_INDEX}${cs}devices${cs}${type}" "$count"
# }

# Recupera l'ID controller
get_controller_id() {
    local type=$1 profile=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    get_vm_config "${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}"
}

# Imposta l'ID controller
set_controller_id() {
    local type=$1 profile=$2 id=$3
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    set_vm_config "${VM_CONFIG_INDEX}${cs}${VM_CONFIG_CONTROLLER_NAME}${cs}${type}${cs}${profile}" "$id"
    log_debug "Controller registrato: ${type}::${profile} -> $id"
}

# Recupera il tipo dispositivo per indice
get_device_type() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    get_vm_config "${index}${cs}type"
}

# Imposta il tipo dispositivo per indice
set_device_type() {
    local index=$1 device_type=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    set_vm_config "${index}${cs}type" "$device_type"
}

# Recupera il profilo dispositivo per indice
get_device_profile() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    get_vm_config "${index}${cs}profile"
}

# Imposta il profilo dispositivo per indice
set_device_profile() {
    local index=$1 profile=$2
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    set_vm_config "${index}${cs}profile" "$profile"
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

    local regex="^([1-9][0-9]*)${cs}type\$"

    for key in "${!VM_CONFIG[@]}"; do
        if [[ "$key" =~ $regex ]]; then
            local id="${BASH_REMATCH[1]}"
            local type="${VM_CONFIG[$key]}"
            [[ "$type" == "$type_filter" ]] && seen["$id"]=1
        fi
    done

    echo "${#seen[@]}"
}




