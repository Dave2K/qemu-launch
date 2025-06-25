#!/bin/bash
# File: modules/device/ide.sh
# Gestione dispositivi IDE

drive_attach_device() {
    local index_config=$1
    local index_device=$2
    
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_FORMAT_NAME" true)
    local cache=$(get_config_param "$index_config" "$DEVICE_PARAM_CACHE_NAME" true)
    local readonly=$(get_config_param "$index_config" "$DEVICE_PARAM_READONLY_NAME" true)
    local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME" true)
    local media=$(get_config_param "$index_config" "$DEVICE_PARAM_MEDIA_NAME" true)

    set_device_param "$index_device" "$DEVICE_PARAM_FILE_NAME" "$file"
    set_device_param "$index_device" "$DEVICE_PARAM_FORMAT_NAME" "$format"
    set_device_param "$index_device" "$DEVICE_PARAM_CACHE_NAME" "$cache"
    set_device_param "$index_device" "$DEVICE_PARAM_READONLY_NAME" "$readonly"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
    set_device_param "$index_device" "$DEVICE_PARAM_MEDIA_NAME" "$media"
}

qemu_drive_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME" true)
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME" true)
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME" true)
    local readonly=$(get_device_param "$index" "$DEVICE_PARAM_READONLY_NAME" true)
    local media=$(get_device_param "$index" "$DEVICE_PARAM_MEDIA_NAME" true)

    local drive_opts="file=$file"
    [[ -n "$driver" ]] && drive_opts+=",if=$driver"
    [[ -n "$format" ]] && drive_opts+=",format=$format"
    [[ -n "$id" ]] && drive_opts+=",id=$id"
    [[ -n "$cache" ]] && drive_opts+=",cache=$cache"
    [[ -n "$readonly" ]] && drive_opts+=",readonly=$readonly"
    [[ -n "$media" ]] && drive_opts+=",media=$media"

    a_ref+=(
        "-drive"
        "$drive_opts"
    )
}
