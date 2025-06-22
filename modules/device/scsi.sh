#!/bin/bash
# File: modules/device/scsi.sh
# Gestione controller e dispositivi SCSI

scsi_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_trace " Configurazione controller SCSI richiesta dal dispositivo #$index"

    # Recupera informazioni dispositivo
    local device_type=$(get_device_type "$index")
    local device_profile=$(get_device_profile "$index")
    # local controller_id=$(get_controller_id "$device_type" "$device_profile")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
                
    local device_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    # Recupera parametri configurazione
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local queues=$(get_device_param "$index" "$DEVICE_PARAM_QUEUES_NAME")
    local iothread=$(get_device_param "$index" "$DEVICE_PARAM_IOTHREAD_NAME")
    
    log_trace "    Tipo dispositivo: $device_type"
    log_trace "    Profilo: $device_profile"
    log_trace "    ID controller: $controller_id"
    log_trace "    ID dispositivo: $device_id"
    log_trace "    Driver: $driver"
    log_trace "    Code: $queues"
    log_trace "    [optional I/O thread: $iothread"
    
    # Gestione valore speciale {auto} per le code
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        log_debug "  Code calcolate automaticamente: $queues"
    fi
    
    # Configurazione I/O thread se necessario
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$controller_id"
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
    fi
    
    # Aggiungi argomenti QEMU per il controller
    a_ref+=(
        "-device"
        "$driver,id=$controller_id,num_queues=$queues$iothread_option"
    )
}

scsi_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace " Configurazione SCSI per dispositivo #$index"
    
    # Recupera parametri dispositivo
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
    
    log_trace "    File: $file"
    log_trace "    Format: $format"
    log_trace "    Cache: $cache"
    log_trace "    Discard: $discard"
    log_trace "    ID: $id"
    log_trace "    Controller ID: $controller_id"
    log_trace "    [optional] AIO: $aio"
    log_trace "    [optional] detect_zeroes: $detect_zeroes"
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    [[ -n "$aio" ]] && advanced_options+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && advanced_options+=",detect-zeroes=$detect_zeroes"
    
    # Aggiungi argomenti QEMU per il dispositivo
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "scsi-hd,drive=$id,bus=$controller_id.0"
    )
}