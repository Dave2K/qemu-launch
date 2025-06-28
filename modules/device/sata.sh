#!/bin/bash
# File: modules/device/sata.sh
# Gestione dispositivi SATA con supporto macOS

declare -gA SATA_CONTROLLERS=()
declare -gA SATA_PORT_ALLOCATIONS=()

sata_attach_device() {
    local index_config=$1
    local index_device=$2
    
    # Recupera parametri configurazione
    local profile=$(get_config_param "$index_config" "$DEVICE_PARAM_PROFILE_NAME")
    local media=$(get_config_param "$index_config" "$DEVICE_PARAM_MEDIA_NAME")
    local port=$(get_config_param "$index_config" "$DEVICE_PARAM_PORT_NAME" true)
    local rotation_rate=$(get_config_param "$index_config" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)

    # Configurazione controller
    local controller_id="ich9-ahci"
    if [[ -z "${SATA_CONTROLLERS[$controller_id]}" ]]; then
        SATA_CONTROLLERS["$controller_id"]=1
        SATA_PORT_ALLOCATIONS["$controller_id"]="0,1,2,3,4,5"
    fi

    # Assegnazione porta automatica
    if [[ -z "$port" || "$port" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        port=$(allocate_sata_port "$controller_id")
    fi

    # Configurazione specifica per macOS
    if [[ "$profile" == "$DEVICE_PROFILE_TYPE_MACOS_NAME" ]]; then
        # Sovrascrive solo se necessario
        if [[ "$media" == "cdrom" ]]; then
            set_device_param "$index_device" "$DEVICE_PARAM_DEVICE_DRIVER_NAME" "ide-cd"
            set_device_param "$index_device" "$DEVICE_PARAM_READONLY_NAME" "on"
        fi
        
        [[ -n "$rotation_rate" ]] && set_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" "$rotation_rate"
    fi

    # Imposta parametri comuni
    set_device_param "$index_device" "$DEVICE_PARAM_BUS_NAME" "$controller_id.$port"
}

allocate_sata_port() {
    local controller_id="$1"
    local port_list="${SATA_PORT_ALLOCATIONS[$controller_id]}"
    local port="${port_list%%,*}"
    SATA_PORT_ALLOCATIONS["$controller_id"]="${port_list#*,}"
    echo "$port"
}

qemu_sata_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    # Parametri dispositivo
    local drive_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local bus=$(get_device_param "$index" "$DEVICE_PARAM_BUS_NAME")
    local device_driver=$(get_device_param "$index" "$DEVICE_PARAM_DEVICE_DRIVER_NAME")
    local rotation_rate=$(get_device_param "$index" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)

    # Costruzione opzioni dispositivo
    local device_opts="drive=$drive_id,bus=$bus"
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"

    a_ref+=(
        "-device"
        "$device_driver,$device_opts"
    )
}