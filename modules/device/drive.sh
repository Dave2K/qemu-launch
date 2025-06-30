#!/bin/bash
# File: modules/device/drive.sh

drive_attach_device() {
    local index_config=$1
    local index_device=$2
    
    # Lista ordinata di parametri da estrarre
    local params_request=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_READONLY_NAME"
        # "$DEVICE_PARAM_DRIVER_NAME"
        "$DEVICE_PARAM_DRIVE_MEDIA_NAME"
        "$DEVICE_PARAM_DRIVE_BUS_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"

        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )

    # # Estrai e imposta tutti i parametri
    # for param in "${params[@]}"; do
    #     local value=$(get_config_param "$index_config" "$param" true)
    #     [[ -n "$value" ]] && set_device_param "$index_device" "$param" "$value"
    # done

    transfer_params_from_config_to_device "$index_config" "$index_device" params_request
}

qemu_drive_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    # Mappa parametri -> opzioni QEMU
    declare -A drive_params_requested=(
        ["$DEVICE_PARAM_DRIVE_FILE_NAME"]="file"        
        # ["$DEVICE_PARAM_DRIVER_NAME"]="if"
        ["$DEVICE_PARAM_DRIVE_FORMAT_NAME"]="format"
        ["$DEVICE_PARAM_ID_NAME"]="id"
        ["$DEVICE_PARAM_DRIVE_CACHE_NAME"]="cache"
        ["$DEVICE_PARAM_DRIVE_READONLY_NAME"]="readonly"
        ["$DEVICE_PARAM_DRIVE_MEDIA_NAME"]="media"
        ["$DEVICE_PARAM_DRIVE_DISCARD_NAME"]="discard"

        ["$DEVICE_PARAM_DRIVE_INTERFACE_NAME"]="if"
    )

    # # # Costruisci le opzioni del drive
    # # local drive_opts=""
    # # for param in "${!drive_params[@]}"; do
    # #     local value=$(get_device_param "$index" "$param" true)
    # #     local opt_name="${drive_params[$param]}"
        
    # #     [[ -n "$value" ]] && drive_opts+="${drive_opts:+,}$opt_name=$value"
    # # done
    local drive_params=$(get_qemu_params "$index" drive_params_requested)
    # local drive_opts=$(get_options "$index" drive_params)
    
    # Gestione speciale per il bus (rimuove numero porta)
    local bus=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_BUS_NAME" true)
    [[ -n "$bus" ]] && drive_params+=",bus=${bus%.*}"

    a_ref+=(
        "-drive"
        "$drive_params"
    )
}