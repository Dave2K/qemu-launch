#!/bin/bash
# File: modules/scsi.sh

scsi_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local queues=$(get_device_param "$index" "$DEVICE_PARAM_QUEUES_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local iothread=$(get_device_param "$index" "$DEVICE_PARAM_IOTHREAD_NAME")
    local device_profile=$(get_device_profile "$index")
    
    log_debug "Creazione controller SCSI: $id (profilo: $device_profile)"
    log_debug "  Driver: $driver"
    log_debug "  Queues: $queues"
    log_debug "  Iothread: $iothread"
    
    # Gestione valore speciale {auto}
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        log_debug "  Auto-calcolo code SCSI: $queues"
    fi
    
    # Creazione iothread se necessario
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=(
            "-object" "iothread,id=$iothread_id"
        )
        iothread_option=",iothread=$iothread_id"
    fi
    
    a_ref+=(
        "-device"
        "$driver,id=$id,num_queues=$queues$iothread_option"
    )
}

scsi_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Collegamento dispositivo SCSI #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$VM_CONFIG_CONTROLLER_KEY")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME")
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME")
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    [[ -n "$aio" ]] && advanced_options+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && advanced_options+=",detect-zeroes=$detect_zeroes"
    
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "scsi-hd,drive=$id,bus=$controller_id.0"
    )
}