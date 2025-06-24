#!/bin/bash
# File: modules/device/ide.sh
# Gestione dispositivi IDE

ide_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione IDE per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "    File: $file"
    log_trace "    Format: $format"
    log_trace "    Cache: $cache"
    log_trace "    ID: $id"

    a_ref+=(
        "-drive"
        "file=$file,if=ide,format=$format,id=$id,cache=$cache"
    )
}

qemu_ide_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione IDE per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "    File: $file"
    log_trace "    Format: $format"
    log_trace "    Cache: $cache"
    log_trace "    ID: $id"

    a_ref+=(
        "-drive"
        "file=$file,if=ide,format=$format,id=$id,cache=$cache"
    )
}