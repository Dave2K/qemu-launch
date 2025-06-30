#!/bin/bash
# File: modules/device/drive.sh

drive_attach_device() {
    local index_config=$1
    local index_device=$2
    
    # Lista ordinata di parametri da estrarre
    local params=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_READONLY_NAME"
        # "$DEVICE_PARAM_DRIVE_DRIVER_NAME"
        "$DEVICE_PARAM_DRIVE_MEDIA_NAME"
        "$DEVICE_PARAM_DRIVE_BUS_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"

        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )

    # Estrai e imposta tutti i parametri
    for param in "${params[@]}"; do
        local value=$(get_config_param "$index_config" "$param" true)
        [[ -n "$value" ]] && set_device_param "$index_device" "$param" "$value"
    done
}

qemu_drive_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    # Mappa parametri -> opzioni QEMU
    declare -A drive_params=(
        ["$DEVICE_PARAM_DRIVE_FILE_NAME"]="file"        
        # ["$DEVICE_PARAM_DRIVE_DRIVER_NAME"]="if"
        ["$DEVICE_PARAM_DRIVE_FORMAT_NAME"]="format"
        ["$DEVICE_PARAM_ID_NAME"]="id"
        ["$DEVICE_PARAM_DRIVE_CACHE_NAME"]="cache"
        ["$DEVICE_PARAM_DRIVE_READONLY_NAME"]="readonly"
        ["$DEVICE_PARAM_DRIVE_MEDIA_NAME"]="media"
        ["$DEVICE_PARAM_DRIVE_DISCARD_NAME"]="discard"

        ["$DEVICE_PARAM_DRIVE_INTERFACE_NAME"]="if"
    )

    # Costruisci le opzioni del drive
    local drive_opts=""
    for param in "${!drive_params[@]}"; do
        local value=$(get_device_param "$index" "$param" true)
        local opt_name="${drive_params[$param]}"
        
        [[ -n "$value" ]] && drive_opts+="${drive_opts:+,}$opt_name=$value"
    done

    # Gestione speciale per il bus (rimuove numero porta)
    local bus=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_BUS_NAME" true)
    [[ -n "$bus" ]] && drive_opts+=",bus=${bus%.*}"

    a_ref+=(
        "-drive"
        "$drive_opts"
    )
}