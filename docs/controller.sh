# File: modules/controller.sh
# Gestione controller storage per QEMU

declare -A used_sata_ports=()

# Trova porta SATA disponibile
get_next_available_port() {
    local profile=$1
    for ((port=0; port<$DEVICE_PARAM_; port++)); do
        local port_key="${profile}_${port}"
        [[ ! -v used_sata_ports["$port_key"] ]] && {
            used_sata_ports["$port_key"]=1
            echo $port
            return
        }
    done
    die "Nessuna porta SATA disponibile per: $profile"
}

# Crea iothread se necessario
create_iothread() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local controller_key=$3
    local type=$4
    local profile=$5
    
    local iothread=$(get_storage_param p_ref "iothread" "$type" "$profile")
    [[ "$iothread" == "true" ]] && {
        local iothread_id="iothread_${controller_key}"
        arr_ref+=("-object" "iothread,id=$iothread_id")
        echo "$iothread_id"
    }
}

# Configura controller SCSI
setup_scsi_controller() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    local iothread_id=$4
    
    local driver=$(get_storage_param p_ref "driver" "scsi" "$profile")
    local queues=$(get_storage_param p_ref "queues" "scsi" "$profile")
    
    # Gestione valore {auto}
    if [[ "$queues" == "{auto}" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
    fi
    
    local args="id=scsi_ctrl_${profile},num_queues=${queues}"
    [[ -n "$iothread_id" ]] && args+=",iothread=$iothread_id"
    
    arr_ref+=("-device" "$driver,$args")
}

# Configura controller NVMe
setup_nvme_controller() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    local iothread_id=$4
    
    local driver=$(get_storage_param p_ref "driver" "$DEVICE_TYPE_NVME_NAME" "$profile")
    local max_ioqpairs=$(get_storage_param p_ref "$DEVICE_PARAM_MAX-IOQPAIRS_NAME" "$DEVICE_TYPE_NVME_NAME" "$profile")
    
    # Gestione valore {auto}
    if [[ "$max_ioqpairs" == "{auto}" ]]; then
        max_ioqpairs=$((VM_SMP_CORES > 8 ? 8 : VM_SMP_CORES))
    fi
    
    local args="id=$DEVICE_TYPE_NVME_NAME_ctrl_${profile},serial=${VM_NAME_SANITIZED}_$DEVICE_TYPE_NVME_NAME"
    [[ -n "$max_ioqpairs" ]] && args+=",max_ioqpairs=$max_ioqpairs"
    [[ -n "$iothread_id" ]] && args+=",iothread=$iothread_id"
    
    arr_ref+=("-device" "$driver,$args")
}

# Configura controller SATA
setup_sata_controller() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    local iothread_id=$4
    
    local driver=$(get_storage_param p_ref "driver" "$DEVICE_TYPE_SATA_NAME" "$profile")
    local ports=$(get_storage_param p_ref "ports" "$DEVICE_TYPE_SATA_NAME" "$profile")
    
    local args="id=sata_ctrl_${profile}"
    [[ -n "$ports" ]] && args+=",ports=$ports"
    arr_ref+=("-device" "$driver,$args")
}

# Configura controller VirtIO
setup_virtio_controller() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    local iothread_id=$4
    
    local driver=$(get_storage_param p_ref "driver" "virtio" "$profile")
    local queues=$(get_storage_param p_ref "queues" "virtio" "$profile")
    
    # Gestione valore {auto}
    if [[ "$queues" == "{auto}" ]]; then
        queues=$((VM_SMP_CORES > 2 ? 2 : VM_SMP_CORES))
    fi
    
    local args="id=virtio_ctrl_${profile}"
    [[ -n "$iothread_id" ]] && args+=",iothread=$iothread_id"
    [[ -n "$queues" ]] && args+=",num_queues=$queues"
    
    arr_ref+=("-device" "$driver,$args")
}

# Collega dispositivo SCSI
attach_scsi_device() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    arr_ref+=("-device" "scsi-hd,drive=${p_ref["id"]},bus=scsi_ctrl_${profile}.0")
}

# Collega dispositivo SATA con porta automatica
attach_sata_device() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    
    local port_value=$(get_storage_param p_ref "port" "$DEVICE_TYPE_SATA_NAME" "$profile")
    [[ "$port_value" == "{auto}" ]] && 
        port_value=$(get_next_available_port "$profile")
    
    arr_ref+=("-device" "ide-hd,drive=${p_ref["id"]},bus=$DEVICE_TYPE_SATA_NAME_ctrl_${profile}.${port_value}")
}

# Collega dispositivo NVMe
attach_$DEVICE_TYPE_NVME_NAME_device() {
    local -n p_ref=$1
    local -n arr_ref=$2
    local profile=$3
    arr_ref+=("-device" "$DEVICE_TYPE_NVME_NAME-ns,drive=${p_ref["id"]},bus=$DEVICE_TYPE_NVME_NAME_ctrl_${profile}")
}

# Collega dispositivo VirtIO
attach_virtio_device() {
    local -n p_ref=$1
    local -n arr_ref=$2
    arr_ref+=("-device" "virtio-blk-pci,drive=${p_ref["id"]}")
}

# Collega dispositivo IDE
attach_ide_device() {
    local -n p_ref=$1
    local -n arr_ref=$2
    arr_ref+=("-device" "ide-hd,drive=${p_ref["id"]}")
}

# Costruisci argomenti QEMU per controller
build_qemu_controller_args() {
    local -n a_ref=$1
    a_ref=()
    declare -A controllers_created=()
    
    # Fase 1: Crea controller
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local profile=${params["profile"]:-"default"}
        
        [[ "$type" =~ ^(scsi|$DEVICE_TYPE_SATA_NAME|$DEVICE_TYPE_NVME_NAME|virtio)$ ]] || continue
        
        local controller_key="${type}_${profile}"
        [[ -v controllers_created["$controller_key"] ]] && continue
        
        local iothread_id=$(create_iothread params a_ref "$controller_key" "$type" "$profile")
        
        case "$type" in
            $DEVICE_TYPE_SCSI_NAME) setup_scsi_controller params a_ref "$profile" "$iothread_id" ;;
            $DEVICE_TYPE_NVME_NAME) setup_nvme_controller params a_ref "$profile" "$iothread_id" ;;
            $DEVICE_TYPE_SATA_NAME) setup_sata_controller params a_ref "$profile" "$iothread_id" ;;
            virtio) setup_virtio_controller params a_ref "$profile" "$iothread_id" ;;
        esac
        
        controllers_created["$controller_key"]=1
    done

    # Fase 2: Collega dispositivi
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local profile=${params["profile"]:-"default"}
        
        case "$type" in
            $DEVICE_TYPE_SCSI_NAME) attach_scsi_device params a_ref "$profile" ;;
            DEVICE_TYPE_S_NAME) attach_sata_device params a_ref "$profile" ;;
            $DEVICE_TYPE_NVME_NAME) attach_nvme_device params a_ref "$profile" ;;
            virtio) attach_virtio_device params a_ref ;;
            ide) attach_ide_device params a_ref ;;
        esac
    done
}