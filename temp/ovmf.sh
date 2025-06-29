#!/bin/bash
# File: modules/device/ovmf-vars.sh
# Gestione variabili OVMF (variabili)

ovmf_attach_device() {
    local index_config=$1
    local index_device=$1
    
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local readonly=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_READONLY_NAME")

    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME" "$format"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" "$file"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_READONLY_NAME" "$readonly"
}

qemu_ovmf_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local format=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    local file=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local readonly=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_READONLY_NAME")
        
    a_ref+=(
        "-drive"
        "file=$file,if=pflash,format=$format,id=$id,readonly=$readonly"
    )
}