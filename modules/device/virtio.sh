#!/bin/bash
# File: modules/device/virtio.sh
# Gestione dispositivi VirtIO Block

virtio_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione VirtIO Block per dispositivo #$index"
    
    # Recupera parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
    local queues=$(get_device_param "$index" "$DEVICE_PARAM_QUEUES_NAME")
    local iothread=$(get_device_param "$index" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    
    log_trace "    File: $file"
    log_trace "    Format: $format"
    log_trace "    Cache: $cache"
    log_trace "    Discard: $discard"
    log_trace "    ID: $id"
    log_trace "    Code: $queues"
    log_trace "    [optional I/O thread: $iothread"
    log_trace "    [optional aio: $aio"
    log_trace "    [optional detect_zeroes: $detect_zeroes"

    # Opzioni avanzate
    local advanced_options=""
    [[ -n "$aio" ]] && advanced_options+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && advanced_options+=",detect-zeroes=$detect_zeroes"
    
    # Creazione IOThread se necessario
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
    fi

    # CORREZIONE PRINCIPALE: collega esplicitamente il drive al dispositivo
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=drive_$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "virtio-blk-pci,drive=drive_$id,id=$id,num-queues=$queues$iothread_option"
    )
}
