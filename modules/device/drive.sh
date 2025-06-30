#!/bin/bash
# File: modules/device/drive.sh

drive_attach_device() {
    local index_config=$1
    local index_device=$2
    
    local drive_params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_READONLY_NAME"
        "$DEVICE_PARAM_DRIVE_MEDIA_NAME"
        "$DEVICE_PARAM_DRIVE_BUS_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" drive_params_requested
}

qemu_drive_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    declare -A drive_params_requested=(
        ["$DEVICE_PARAM_ID_NAME"]="id"
        ["$DEVICE_PARAM_DRIVE_FILE_NAME"]="file"        
        ["$DEVICE_PARAM_DRIVE_FORMAT_NAME"]="format"
        ["$DEVICE_PARAM_DRIVE_CACHE_NAME"]="cache"
        ["$DEVICE_PARAM_DRIVE_READONLY_NAME"]="readonly"
        ["$DEVICE_PARAM_DRIVE_MEDIA_NAME"]="media"
        ["$DEVICE_PARAM_DRIVE_DISCARD_NAME"]="discard"
        ["$DEVICE_PARAM_DRIVE_AIO_NAME"]="aio"
        ["$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"]="detect_zeroes"
        ["$DEVICE_PARAM_DRIVE_INTERFACE_NAME"]="if"
    )
    local drive_params=$(get_qemu_params "$index" drive_params_requested)
    
    # Gestione speciale per il bus (rimuove numero porta)
    local bus=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_BUS_NAME" true)
    [[ -n "$bus" ]] && drive_params+=",bus=${bus%.*}"

    a_ref+=(
        "-drive"
        "$drive_params"
    )
}