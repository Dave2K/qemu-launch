#!/bin/bash
# File: modules/device/disk.sh

disk_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "  Configurazione DISK per dispositivo #$index_config"
    
    # Ottieni parametri
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")

    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" $file
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME" $format
}

qemu_disk_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione QEMU DISK per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    a_ref+=(
        "-drive"
        "file=$file,media=disk,id=$id"
    )
}