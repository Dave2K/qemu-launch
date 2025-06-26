#!/bin/bash
# File: modules/device/virtio.sh
# Gestione dispositivi VirtIO Block

# Flag per evitare doppia aggiunta del controller in QEMU
QEMU_VIRTIO_CONTROLLER_ALREADY_ADDED=false

# Array associativo globale per tracciare eventuali controller allocati
declare -gA VIRTIO_CONTROLLER_ALLOCATIONS

generate_controller_virtio_id() {
    local index_device=$1

    local type_device=$(get_device_type "$index_device")
    local type_device=$(get_device_param "$index_device" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_AIO_NAME" true)

    echo $(generate_controller_id "$controller_type" "$controller_profile" "$aio")
}

virtio_attach_device() {
    local index_config=$1
    local index_device=$2

    log_trace "Configurazione del dispositivo VirtIO Block (index=$index_config → $index_device)"

    # Lettura parametri dal profilo
    local file=$(get_config_param "$index_config" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_config_param "$index_config" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_config_param "$index_config" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_config_param "$index_config" "$DEVICE_PARAM_DISCARD_NAME")
    local aio=$(get_config_param "$index_config" "$DEVICE_PARAM_AIO_NAME" true)
    local detect_zeroes=$(get_config_param "$index_config" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_config_param "$index_config" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")

    # Gestione {auto} per num-queues
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$(get_total_vcpus)
        log_debug "VirtIO: queues impostate automaticamente a $queues (via get_total_vcpus)"
    fi

    # Salvataggio parametri nel dispositivo
    set_device_param "$index_device" "$DEVICE_PARAM_FILE_NAME" "$file"
    set_device_param "$index_device" "$DEVICE_PARAM_FORMAT_NAME" "$format"
    set_device_param "$index_device" "$DEVICE_PARAM_CACHE_NAME" "$cache"
    set_device_param "$index_device" "$DEVICE_PARAM_DISCARD_NAME" "$discard"
    set_device_param "$index_device" "$DEVICE_PARAM_AIO_NAME" "$aio"
    set_device_param "$index_device" "$DEVICE_PARAM_DETECTZEROS_NAME" "$detect_zeroes"
    set_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
    set_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" "$iothread"
    set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME" "$driver"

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
    local file=$(get_device_param "$index_device" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index_device" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index_device" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index_device" "$DEVICE_PARAM_DISCARD_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index_device" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local driver=$(get_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME")

    # Ricava controller_id coerente con attach_device
    local controller_type=$(get_device_type "$index_device")
    local controller_profile="$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
    local custom_param="$aio"
    local controller_id=$(generate_controller_id "$controller_type" "$controller_profile" "$custom_param")

    # Aggiungi controller solo una volta
    if [[ "$QEMU_VIRTIO_CONTROLLER_ALREADY_ADDED" != true ]]; then
        a_ref+=("-device" "$driver,id=$controller_id")
        QEMU_VIRTIO_CONTROLLER_ALREADY_ADDED=true
    fi

    # Opzioni avanzate per il drive
    local drive_opts="file=$file,if=none,format=$format,id=drive_$id,cache=$cache,discard=$discard"
    [[ -n "$aio" ]] && drive_opts+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && drive_opts+=",detect-zeroes=$detect_zeroes"

    a_ref+=("-drive" "$drive_opts")

    # IOThread se richiesto
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=("-object" "iothread,id=$iothread_id")
        iothread_option=",iothread=$iothread_id"
        log_debug "VirtIO: IOThread creato con id=$iothread_id"
    fi

    # Device
    local device_opts="drive=drive_$id,id=$id"
    [[ -n "$queues" ]] && device_opts+=",num-queues=$queues"
    device_opts+="$iothread_option"

    a_ref+=("-device" "$driver,$device_opts")

    log_debug "QEMU: dispositivo VirtIO Block '$id' configurato"
}
