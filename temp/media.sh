#!/bin/bash
# File: modules/device/cdrom.sh
# Gestione dispositivi CD-ROM

media_attach_device() {
    local index_config=$1
    local index_device=$2
    
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local media=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_MEDIA_NAME")
    local readonly=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_READONLY_NAME")

    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" $file
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_MEDIA_NAME" $media
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_READONLY_NAME" $readonly
}

qemu_media_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local file=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local media=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_MEDIA_NAME")
    local readonly=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_READONLY_NAME")
    
    a_ref+=(
        "-drive"
        "file=$file,media=$media,id=$id,readonly=$readonly"
    )
}