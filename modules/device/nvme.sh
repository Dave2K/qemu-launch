#!/bin/bash
# File: modules/device/nvme.sh
# Gestione controller e dispositivi NVMe

# Array associativo globale per tracciare i namespace allocati
declare -gA NVME_NS_ALLOCATIONS

# Array associativo globale per tracciare i controller allocati
declare -gA NVME_CONTROLLER_ALLOCATIONS

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_NVME_CONTROLLER_ADDED


generate_controller_nvme_id() {
    local index_config=$1
    local index_device=$2
    local type_device=$(get_device_type "$index_device")
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local aio=$(get_device_param "$index_device" "$DEVICE_PARAM_AIO_NAME")
    local max_ioqpairs=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
    local custom="${aio}_${max_ioqpairs}"
   
    echo $(generate_controller_id "$type_device" "${profile}_${custom}")
}

# Allocazione del namespace NVMe (da 1 a 256), restituisce l'ID libero via riferimento
nvme_allocate_namespace_id() {
    local controller_id="$1"
    local -n __ns_id_ref="$2"

    local allocated_ns="${NVME_NS_ALLOCATIONS[$controller_id]}"
    for ((i=1; i<=256; i++)); do
        if [[ -z "$allocated_ns" ]] || [[ ! "$allocated_ns" =~ (^|,)$i(,|$) ]]; then
            __ns_id_ref=$i

            # Aggiorna la lista
            if [[ -z "$allocated_ns" ]]; then
                NVME_NS_ALLOCATIONS["$controller_id"]="$i"
            else
                NVME_NS_ALLOCATIONS["$controller_id"]+=",${i}"
            fi

            return 0
        fi
    done

    log_error "Nessun namespace disponibile per il controller '$controller_id'"
    die
}

generate_nvme_serial() {
    local prefix="QMU"
    local timestamp=$(date +%s%N | cut -b1-13)
    local random=$(head /dev/urandom | tr -dc A-Z0-9 | head -c 4)
    echo "${prefix}${timestamp}${random}"
}

nvme_attach_device() {
    local index_config=$1
    local index_device=$2

    local nvme_params_requested=(
        "$DEVICE_PARAM_FILE_NAME"
        "$DEVICE_PARAM_FORMAT_NAME"
        "$DEVICE_PARAM_CACHE_NAME"
        "$DEVICE_PARAM_DISCARD_NAME"
        "$DEVICE_PARAM_AIO_NAME"
        "$DEVICE_PARAM_INTERFACE_NAME"        
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" nvme_params_requested

    # Crea controller una volta sola per controller_id
    local controller_id=$(generate_controller_nvme_id "$index_config" "$index_device")
    local index_controller
    
    if [[ -z "${NVME_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        local max_ioqpairs=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
        set_device_param "$index_controller" "$DEVICE_PARAM_SERIAL_NAME" "$(generate_nvme_serial)"
        set_device_param "$index_controller" "$DEVICE_PARAM_MAXIOQPAIRS_NAME" "$max_ioqpairs"

        NVME_CONTROLLER_ALLOCATIONS["$controller_id"]="$index_controller"
        NVME_NS_ALLOCATIONS["$controller_id"]=""
    else
        # Controller esistente - recupera l'indice
        index_controller="${NVME_CONTROLLER_ALLOCATIONS[$controller_id]}"
    fi
    
    # Alloca un nuovo NSID
    local ans_id
    nvme_allocate_namespace_id "$controller_id" ans_id
    local namespace_id=$(generate_namespace_id "$ans_id")

    # Crea namespace e collega controller/drive
    local index_namespace
    add_device index_namespace "$DEVICE_TYPE_NAMESPACE_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$namespace_id"
    set_device_param "$index_namespace" "$DEVICE_PARAM_NSID_NAME" "$ans_id"

    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
    set_device_param "$index_device" "$DEVICE_PARAM_NAMESPACEINDEX_NAME" "$index_namespace"

    log_debug "Dispositivo NVMe collegato al controller condiviso (nsid=$ans_id)"
}

qemu_nvme_attach_device() {
    local index_device=$1
    local -n a_ref=$2

    local device_id=$(get_device_id "$index_device")
    
    local index_controller=$(get_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_param "$index_controller" "$DEVICE_PARAM_ID_NAME")
    
    # Aggiungi controller se non già fatto per questo controller_id
    if [[ -z "${QEMU_NVME_CONTROLLER_ADDED[$controller_id]}" ]]; then
        local serial=$(get_device_param "$index_controller" "$DEVICE_PARAM_SERIAL_NAME")
        local max_ioqpairs=$(get_device_param "$index_controller" "$DEVICE_PARAM_MAXIOQPAIRS_NAME" true)
        local controller_opts=""

        [[ -n "$max_ioqpairs" ]] && controller_opts+=",max_ioqpairs=$max_ioqpairs"
        a_ref+=(
            "-device"
            "nvme,id=$controller_id,serial=$serial$controller_opts"
        )

        QEMU_NVME_CONTROLLER_ADDED[$controller_id]=1
    fi

    # Aggiungi drive
    local drive_args
    qemu_drive_attach_device "$index_device" drive_args
    a_ref+=("${drive_args[@]}")
    
    # Aggiungi namespace
    local index_namespace=$(get_device_param "$index_device" "$DEVICE_PARAM_NAMESPACEINDEX_NAME")
    local nsid=$(get_device_param "$index_namespace" "$DEVICE_PARAM_NSID_NAME")    
    a_ref+=(
        "-device"
        "nvme-ns,drive=$device_id,nsid=$nsid,bus=$controller_id"
    )

    log_debug "QEMU: drive '$device_id' (nsid=$nsid) collegato al controller '$controller_id'"
}