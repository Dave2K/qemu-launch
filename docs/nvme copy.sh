#!/bin/bash
# File: modules/device/nvme.sh
# Gestione controller e dispositivi NVMe

nvme_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Creazione controller NVMe per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local max_ioqpairs=$(get_device_param "$index" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_debug "  Driver: $driver"
    log_debug "  Max IO qpairs: $max_ioqpairs"
    log_debug "  ID: $id"
    
    a_ref+=(
        "-device"
        "$driver,id=$id,max_ioqpairs=$max_ioqpairs"
    )
}

nvme_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Collegamento dispositivo NVMe #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME") # stesso ID del controller
    
    log_debug "  File: $file"
    log_debug "  Format: $format"
    log_debug "  Cache: $cache"
    log_debug "  Discard: $discard"
    log_debug "  ID: $id"
    log_debug "  Controller ID: $controller_id"
    
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard"
        "-device"
        "nvme-ns,drive=$id,bus=$controller_id.0"
    )
}