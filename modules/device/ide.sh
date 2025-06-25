#!/bin/bash
# File: modules/device/ide.sh
# Gestione dispositivi IDE

ide_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "  Configurazione IDE per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_config_param "$index_config" "$DEVICE_PARAM_CACHE_NAME")
    local readonly=$(get_config_param "$index_config" "$DEVICE_PARAM_READONLY_NAME")
    local driver=$(get_config_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    
    set_device_param "$index_device" "$DEVICE_PARAM_FILE_NAME" "$file"
    set_device_param "$index_device" "$DEVICE_PARAM_FORMAT_NAME" "$format"
    set_device_param "$index_device" "$DEVICE_PARAM_CACHE_NAME" "$cache"
    set_device_param "$index_device" "$DEVICE_PARAM_READONLY_NAME")
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME")
}

qemu_ide_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione IDE per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local readonly=$(get_device_param "$index" "$DEVICE_PARAM_READONLY_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    
    a_ref+=(
        "-drive"
        "file=$file,if=$driver,format=$format,id=$id,cache=$cache,readonly=$readonly"
    )
}