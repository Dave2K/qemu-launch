#!/bin/bash
# File: modules/device/cdrom.sh
# Gestione dispositivi CD-ROM

cdrom_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione CDROM per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    log_trace "    File: $file"
    log_trace "    ID: $id"
    
    a_ref+=(
        "-drive"
        "file=$file,media=cdrom,readonly=on,id=$id"
    )
}