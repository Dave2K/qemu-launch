#!/bin/bash
# File: modules/device/virtio.sh
# Gestione dispositivi VirtIO

virtio_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Creazione controller VirtIO per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local queues=$(get_device_param "$index" "$DEVICE_PARAM_QUEUES_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    # Gestione valore speciale {auto}
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 2 ? 2 : VM_SMP_CORES))
        log_debug "  Auto-calcolo code VirtIO: $queues"
    fi
    
    log_trace "  Driver: $driver"
    log_trace "  Queues: $queues"
    log_trace "  ID: $id"
    
    a_ref+=(
        "-device"
        "$driver,id=$id,num_queues=$queues"
    )
}

virtio_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Collegamento dispositivo VirtIO #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "  File: $file"
    log_trace "  Format: $format"
    log_trace "  Cache: $cache"
    log_trace "  Discard: $discard"
    log_trace "  ID: $id"
    
    a_ref+=(
        "-drive"
        "file=$file,if=virtio,format=$format,id=$id,cache=$cache,discard=$discard"
    )
}