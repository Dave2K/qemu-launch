#!/bin/bash
# File: modules/device/usb.sh
# Gestione dispositivi usb


usb_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione USB per dispositivo #$index"
    
    # Ottieni parametri
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local vendorid=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local productid=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local bus=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME" true)
    
    log_trace "    ID: $id"
    log_trace "    ID: $id"
    log_trace "    ID: $id"
    
    args_ref=(
        # usb wifi
        -device usb-host,vendorid=0x$vendorid,productid=0x$productid,id=usbid_0x2357_0x0109,bus=$XHCI_QEMU_USB_ID.0
    )
}