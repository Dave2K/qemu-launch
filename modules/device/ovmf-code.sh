#!/bin/bash
# File: modules/device/ovmf-code.sh
# Gestione firmware OVMF (codice)

ovmfcode_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione OVMF-CODE per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local readonly=$(get_device_param "$index" "$DEVICE_PARAM_READONLY_NAME")
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "    Driver: $driver"
    log_trace "    Format: $format"
    log_trace "    Readonly: $readonly"
    log_trace "    File: $file"
    log_trace "    ID: $id"
    
    a_ref+=(
        "-drive"
        "file=$file,if=pflash,format=$format,readonly=$readonly,id=$id"
    )
}