#!/bin/bash
# File: modules/device/scsi.sh
# Gestione controller e dispositivi SCSI

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_SCSI_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA SCSI_CONTROLLER_ALLOCATIONS

generate_controller_scsi_id() {
    local index_device=$1
    local type_device=$(get_device_type "$index_device")
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    
    echo $(generate_controller_id "$type_device" "${profile}_${queues}_${iothread}")
}

scsi_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "Configurazione del dispositivo SCSI (index=$index_config → $index_device)"

    # Lettura parametri dal profilo
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    local cache=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_CACHE_NAME")
    local discard=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_DISCARD_NAME")
    local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")
    
    local aio=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)
    local detect_zeroes=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" true)
    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_config_param "$index_config" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local rotation_rate=$(get_config_param "$index_config" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)

    # Gestione {auto} per num-queues
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        log_debug "SCSI: queues impostate automaticamente a $queues"
    fi

    # Salvataggio parametri nel dispositivo
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" "$file"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME" "$format"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_CACHE_NAME" "$cache"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DISCARD_NAME" "$discard"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME" "$driver"

    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" "$aio"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" "$detect_zeroes"
    set_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
    set_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" "$iothread"
    set_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" "$rotation_rate"

    local controller_id=$(generate_controller_scsi_id "$index_device")
    if [[ -z "${SCSI_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        local index_controller
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        set_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
        SCSI_CONTROLLER_ALLOCATIONS["$controller_id"]=""
    fi
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
}

qemu_scsi_attach_device() {
    local index_device=$1
    local -n a_ref=$2
    
    log_trace "Generazione argomenti QEMU per SCSI (index=$index_device)"

    local id=$(get_device_param "$index_device" "$DEVICE_PARAM_ID_NAME")
    local file=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local format=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    local cache=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_CACHE_NAME")
    local discard=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DISCARD_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" true)
    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local driver=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME")
    local rotation_rate=$(get_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    local controller_id=$(get_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME")

    # Drive options
    local drive_opts="file=$file,if=none,format=$format,id=drive_$id,cache=$cache,discard=$discard"
    [[ -n "$aio" ]] && drive_opts+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && drive_opts+=",detect-zeroes=$detect_zeroes"

    a_ref+=("-drive" "$drive_opts")

    # IOThread if requested
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
        log_debug "SCSI: IOThread creato con id=$iothread_id"
    fi

    # Aggiungi controller se non già fatto
    if [[ "${QEMU_SCSI_CONTROLLER_ALREADY_ADDED[$controller_id]}" != true ]]; then
        local controller_opts="id=$controller_id"
        [[ -n "$queues" ]] && controller_id+=",num_queues=$queues"
        
        a_ref+=(
            "-device"
            "$driver,$controller_opts$iothread_option"
        )
        QEMU_SCSI_CONTROLLER_ALREADY_ADDED["$controller_id"]=true
    fi

    # Device options - attach to the controller
    local device_opts="drive=drive_$id,bus=$controller_id.0"
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"
    
    a_ref+=(
        "-device"
        "scsi-hd,$device_opts"
    )

    log_debug "QEMU: dispositivo SCSI '$id' configurato su controller '$controller_id'"
}