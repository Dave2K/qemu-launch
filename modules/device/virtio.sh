#!/bin/bash
# File: modules/device/virtio.sh
# Gestione dispositivi VirtIO Block

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_VIRTIO_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA VIRTIO_CONTROLLER_ALLOCATIONS

generate_controller_virtio_id() {
    local index_device=$1

    local type_device=$(get_device_type "$index_device")
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)

    echo $(generate_controller_id "$type_device" "${profile}_${aio}")
}

virtio_attach_device() {
    local index_config=$1
    local index_device=$2

    log_trace "Configurazione del dispositivo VirtIO Block (index=$index_config → $index_device)"

    local virtio_params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
        "$DEVICE_PARAM_DRIVER_NAME"
        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" virtio_params_requested

    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" true)
    # Gestione {auto} per num-queues
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$(get_total_vcpus)
        log_debug "VirtIO: queues impostate automaticamente a $queues (via get_total_vcpus)"
    fi
    set_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" "$queues"

    local device_id=$(get_device_id "$index_device")
    local controller_id=$(generate_controller_virtio_id "$index_device")
    local index_controller
    if [[ -z "${VIRTIO_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        set_device_param "$index_controller" "$DEVICE_PARAM_DRIVEID_NAME" "$device_id"
        
        # set_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
        VIRTIO_CONTROLLER_ALLOCATIONS["$controller_id"]=""

        local iothread=$(get_config_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)
        if [[ "$iothread" == "true" ]]; then
            local iothread_id=$(generate_iothread_id "$index_device")

            local index_iothread
            add_device index_iothread "$DEVICE_TYPE_IOTHREAD_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$iothread_id"

            set_device_param "$index_controller" "$DEVICE_PARAM_IOTHREADID_NAME" "$iothread_id"
            # log_debug "VirtIO: IOThread creato con id=$iothread_id per il controller $controller_id"
        fi
    else
        # Controller esistente - CERCA l'indice
        declare -A controller_search=(
            [type]="$DEVICE_TYPE_CONTROLLER_NAME"
            [id]="$controller_id"
        )
        local matches=$(find_devices_by_params controller_search)
        if [[ -z "$matches" ]]; then
            log_error "Controller VirtIO Block '$controller_id' non trovato!"
            die
        fi
        index_controller=$(get_device_index "${matches[0]}")
    fi    
    # set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
}

qemu_virtio_attach_device() {
    local index_device=$1
    local -n a_ref=$2

    log_trace "Generazione argomenti QEMU per VirtIO Block (index=$index_device)"

    # local id=$(get_device_param "$index_device" "$DEVICE_PARAM_ID_NAME")
    # local file=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    # local format=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    # local cache=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_CACHE_NAME")
    # local discard=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DISCARD_NAME")
    # local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)
    # local detect_zeroes=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" true)
    # local driver=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME")

    # # Drive options
    # local drive_opts="file=$file,if=none,format=$format,id=drive_$id,cache=$cache,discard=$discard"
    # [[ -n "$aio" ]] && drive_opts+=",aio=$aio"
    # [[ -n "$detect_zeroes" ]] && drive_opts+=",detect-zeroes=$detect_zeroes"

    # a_ref+=("-drive" "$drive_opts")

    local virtio_args
    qemu_drive_attach_device "$index_device" virtio_args
    a_ref+=(${virtio_args[*]})

    local index_controller=$(get_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_param "$index_controller" "$DEVICE_PARAM_ID_NAME")

    # local iothread=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local iothread_id=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREADID_NAME" true)

    local drive_id=$(get_device_param "$index_device" "$DEVICE_PARAM_ID_NAME")
    # IOThread if requested
    local iothread_option=""
    # if [[ "$iothread" == "true" ]]; then
    if [[ -n "$iothread_id" ]]; then
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
        log_debug "VirtIO: IOThread creato con id=$iothread_id"
    fi

    # Device options - attach to the controller
    local device_opts="drive=$drive_id,id=$controller_id"
    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    [[ -n "$queues" ]] && device_opts+=",num-queues=$queues"
    device_opts+="$iothread_option"

    a_ref+=("-device" "virtio-blk-pci,$device_opts")

    log_debug "QEMU: dispositivo VirtIO Block '$id' configurato"
}