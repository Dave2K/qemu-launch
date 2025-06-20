#!/bin/bash
# File: modules/device/scsi.sh
# Gestione controller e dispositivi SCSI

scsi_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Creazione controller SCSI per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local queues=$(get_device_param "$index" "$DEVICE_PARAM_QUEUES_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local iothread=$(get_device_param "$index" "$DEVICE_PARAM_IOTHREAD_NAME")
    local device_profile=$(get_device_param "$index" "$DEVICE_PARAM_PROFILE_NAME")

    local type=$(get_device_type "$index")
    local profile=$(get_device_profile "$index")
    
    # Gestione valore speciale {auto}
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        log_debug "  Auto-calcolo code SCSI: $queues"
    fi
    
    log_debug "  Driver: $driver"
    log_debug "  Queues: $queues"
    log_debug "  ID: $id"
    log_debug "  Iothread: $iothread"
    
    # Creazione iothread se necessario
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$type$profile"
        a_ref+=(
            "-object" "iothread,id=$iothread_id"
        )
        iothread_option=",iothread=$iothread_id"
    fi
    
    a_ref+=(
        "-device"
        "$driver,id=$id,num_queues=$queues$iothread_option"
    )
    
    # Registra il controller nella mappa globale
    set_controller_id "$DEVICE_TYPE_SCSI_NAME" "$device_profile" "$id"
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
    local device_profile=$(get_device_param "$index" "$DEVICE_PARAM_PROFILE_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME")
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME")
    
    # Ottieni l'ID del controller dalla mappa globale
    local controller_id=$(get_controller_id "$DEVICE_TYPE_SCSI_NAME" "$device_profile")
    if [[ -z "$controller_id" ]]; then
        die "Controller SCSI non trovato per il profilo: $device_profile"
    fi
    
    log_debug "  File: $file"
    log_debug "  Format: $format"
    log_debug "  Cache: $cache"
    log_debug "  Discard: $discard"
    log_debug "  ID: $id"
    log_debug "  Controller ID: $controller_id"
    log_debug "  AIO: $aio"
    log_debug "  Detect-zeroes: $detect_zeroes"
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    advanced_options+=",aio=$aio"
    advanced_options+=",detect-zeroes=$detect_zeroes"
    
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "scsi-hd,drive=$id,bus=$controller_id.0"
    )
}