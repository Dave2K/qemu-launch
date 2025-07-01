#!/bin/bash
# File: modules/device/nvme.sh
# Gestione controller e dispositivi NVMe

# Flag per evitare doppia aggiunta del controller in QEMU
QEMU_NVME_CONTROLLER_ALREADY_ADDED=false

# Array associativo globale per tracciare i namespace allocati
declare -gA NVME_NS_ALLOCATIONS

# Allocazione del namespace NVMe (da 1 a 256), restituisce l'ID libero via riferimento
nvme_allocate_namespace_id() {
    local controller_id="$1"
    local -n __ns_id_ref="$2"  # Output per riferimento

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
    local random=$(head /dev/urandom | tr -dc A-Z0-9 | head -c 8)
    echo "${prefix}${timestamp}${random}"
}

nvme_attach_device() {
    local index_config=$1
    local index_device=$2

    local nvme_params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"        
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" nvme_params_requested

    # 🔁 Crea controller una volta sola
    local drive_id=$(get_device_id "$index_device")
    local controller_type=$(get_device_type "$index_device")
    local aio=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_AIO_NAME")
    local max_ioqpairs=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
    local custom="${aio}_${max_ioqpairs}"
    local controller_id=$(generate_controller_id "$controller_type" "$custom")
    local index_controller
    if [[ -z "${NVME_NS_ALLOCATIONS[$controller_id]}" ]]; then
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        # set_device_param "$index_controller" "$DEVICE_PARAM_ID_NAME" "$controller_id"
        set_device_param "$index_controller" "$DEVICE_PARAM_SERIAL_NAME" "$(generate_nvme_serial)"
        set_device_param "$index_controller" "$DEVICE_PARAM_MAXIOQPAIRS_NAME" "$max_ioqpairs"

        NVME_NS_ALLOCATIONS["$controller_id"]=""
    else
        # CASO 2: Controller esistente - CERCA l'indice
        declare -A controller_search=(
            [type]="controller"
            [id]="$controller_id"
        )
        local matches=$(find_devices_by_params controller_search)
        read -r -a matches_array <<< "$matches"
        
        if [[ ${#matches_array[@]} -ne 1 ]]; then
            log_error "Controller '$controller_id' non trovato o duplicato"
            die
        fi
        
        index_controller="${matches_array[0]}"
    fi
    
    
    # Alloca un nuovo NSID
    local ans_id
    nvme_allocate_namespace_id "$controller_id" ans_id
    local namespace_id=$(generate_namespace_id "$ans_id")

    # Crea namespace e collega controller/drive
    local index_namespace
    add_device index_namespace "$DEVICE_TYPE_NAMESPACE_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$namespace_id"
    set_device_param "$index_namespace" "$DEVICE_PARAM_NSID_NAME" "$ans_id"

    # set_device_param "$index_namespace" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
    # set_device_param "$index_namespace" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
    # set_device_param "$index_namespace" "$DEVICE_PARAM_DRIVEID_NAME" "$drive_id"
    # set_device_param "$index_namespace" "$DEVICE_PARAM_DRIVEINDEX_NAME" "$index_device"

    # set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
    # set_device_param "$index_device" "$DEVICE_PARAM_NAMESPACEID_NAME" "$namespace_id"
    set_device_param "$index_device" "$DEVICE_PARAM_NAMESPACEINDEX_NAME" "$index_namespace"

    log_debug "Dispositivo NVMe collegato al controller condiviso (nsid=$ns_id)"
}

qemu_nvme_attach_device() {
    local index_device=$1
    local -n a_ref=$2

    # # 1. Ottieni l'ID del device nvme
    # local device_id
    # device_id=$(get_device_id "$index_device")

    # # 2. Trova il namespace associato a questo device
    # declare -A search_conditions=(
    #     [type]="namespace"
    #     [drive_id]="$device_id"
    # )
    # local namespace_matches=()
    # local results
    # results=$(find_devices_by_params search_conditions)
    # read -r -a namespace_matches <<< "$results"

    # if [[ ${#namespace_matches[@]} -ne 1 ]]; then
    #     log_error "Atteso un solo namespace per il device NVMe '$device_id', trovati: ${#namespace_matches[@]} → ${namespace_matches[*]}"
    #     die
    # fi

    # local index_namespace=${namespace_matches[0]}

    # # 3. Estrai parametri dal namespace
    # local controller_id nsid
    # controller_id=$(get_device_param "$index_namespace" "$DEVICE_PARAM_CONTROLLERID_NAME")
    # nsid=$(get_device_param "$index_namespace" "$DEVICE_PARAM_NSID_NAME")

    # # 4. Trova indice del controller
    # declare -A controller_conditions=(
    #     [type]="controller"
    #     [id]="$controller_id"
    # )
    # local controller_matches=()
    # results=$(find_devices_by_params controller_conditions)
    # read -r -a controller_matches <<< "$results"

    # if [[ ${#controller_matches[@]} -ne 1 ]]; then
    #     log_error "Atteso un solo controller con id '$controller_id', trovati: ${#controller_matches[@]} → ${controller_matches[*]}"
    #     die
    # fi

    # local index_controller=${controller_matches[0]}

    local device_id=$(get_device_id "$index_device")
    
    local index_namespace=$(get_device_param "$index_device" "$DEVICE_PARAM_NAMESPACEINDEX_NAME")
    local nsid=$(get_device_param "$index_namespace" "$DEVICE_PARAM_NSID_NAME")
    
    local index_controller=$(get_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_param "$index_controller" "$DEVICE_PARAM_ID_NAME")
    
    # 5. Aggiungi controller se non già fatto
    if [[ "$QEMU_NVME_CONTROLLER_ALREADY_ADDED" != true ]]; then
        # local driver serial max_ioqpairs iothread
        local serial=$(get_device_param "$index_controller" "$DEVICE_PARAM_SERIAL_NAME")
        local max_ioqpairs=$(get_device_param "$index_controller" "$DEVICE_PARAM_MAXIOQPAIRS_NAME" true)

        [[ -n "$max_ioqpairs" ]] && controller_opts+=",max_ioqpairs=$max_ioqpairs"
        a_ref+=(
            "-device"
            "nvme,id=$controller_id,serial=$serial$controller_opts"
        )

        QEMU_NVME_CONTROLLER_ALREADY_ADDED=true
    fi

    # 6. Aggiungi drive
    local drive_args
    qemu_drive_attach_device "$index_device" drive_args
    a_ref+=(${drive_args[*]})
    
    # 7. Aggiungi namespace
    a_ref+=(
        "-device"
        "nvme-ns,drive=$device_id,nsid=$nsid,bus=$controller_id"
    )

    log_debug "QEMU: drive '$device_id' (nsid=$nsid) collegato al controller '$controller_id'"
}


