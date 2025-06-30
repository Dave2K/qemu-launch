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

    echo $(generate_controller_id "$type_device" "$profile" "$aio")
}

virtio_attach_device() {
    local index_config=$1
    local index_device=$2

    log_trace "Configurazione del dispositivo VirtIO Block (index=$index_config → $index_device)"

    # # Lettura parametri dal profilo
    # local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    # local format=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    # local cache=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_CACHE_NAME")
    # local discard=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_DISCARD_NAME")
    # local aio=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)
    # local detect_zeroes=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" true)
    # local iothread=$(get_config_param "$index_config" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    # local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")

    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" "$file"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME" "$format"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_CACHE_NAME" "$cache"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DISCARD_NAME" "$discard"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" "$aio"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" "$detect_zeroes"
    # set_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" "$iothread"
    # set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
    local virtio_params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
        "$DEVICE_PARAM_IOTHREAD_NAME"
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


    local controller_id=$(generate_controller_virtio_id "$index_device")
    if [[ -z "${VIRTIO_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        local index_controller
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        set_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
        VIRTIO_CONTROLLER_ALLOCATIONS["$controller_id"]=""
    fi
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
}

qemu_virtio_attach_device() {
    local index_device=$1
    local -n a_ref=$2

    log_trace "Generazione argomenti QEMU per VirtIO Block (index=$index_device)"

    local id=$(get_device_param "$index_device" "$DEVICE_PARAM_ID_NAME")
    local file=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME")
    local format=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
    local cache=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_CACHE_NAME")
    local discard=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DISCARD_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME" true)
    local driver=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME")

    # Drive options
    local drive_opts="file=$file,if=none,format=$format,id=drive_$id,cache=$cache,discard=$discard"
    [[ -n "$aio" ]] && drive_opts+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && drive_opts+=",detect-zeroes=$detect_zeroes"

    a_ref+=("-drive" "$drive_opts")

    # local nvme_args
    # qemu_drive_attach_device "$index_device" nvme_args
    # a_ref+=(${nvme_args[*]})

    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)

    # IOThread if requested
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
        log_debug "VirtIO: IOThread creato con id=$iothread_id"
    fi

    # Device options - attach to the controller
    local device_opts="drive=drive_$id,id=$id"
    [[ -n "$queues" ]] && device_opts+=",num-queues=$queues"
    device_opts+="$iothread_option"

    a_ref+=("-device" "$driver,$device_opts")

    log_debug "QEMU: dispositivo VirtIO Block '$id' configurato"
}