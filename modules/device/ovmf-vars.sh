#!/bin/bash
# File: modules/device/ovmf-vars.sh
# Gestione variabili OVMF

ovmfvars_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione OVMF-VARS per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "    Driver: $driver"
    log_trace "    Format: $format"
    log_trace "    File: $file"
    log_trace "    ID: $id"
    
    a_ref+=(
        "-drive"
        "file=$file,if=pflash,format=$format,id=$id"
    )
}