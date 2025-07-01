#!/bin/bash
# File: modules/device/scsi.sh
# Gestione dispositivi SCSI nello stile VirtIO

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_SCSI_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA SCSI_CONTROLLER_ALLOCATIONS

generate_controller_scsi_id() {
    local index_device=$1
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local queues=$(get_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" true)
    
    echo "scsi_ctrl_${profile}_${queues}"
}

scsi_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "Configurazione dispositivo SCSI (index=$index_config → $index_device)"

    # Trasferimento parametri drive
    local drive_params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" drive_params_requested

    # Parametri specifici SCSI
    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_config_param "$index_config" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local rotation_rate=$(get_config_param "$index_config" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    
    set_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
    # set_device_param "$index_device" "$DEVICE_PARAM_IOTHREAD_NAME" "$iothread"
    set_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" "$rotation_rate"

    # Gestione automatica delle code
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        set_device_param "$index_device" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
    fi

    # Gestione controller
    local controller_id=$(generate_controller_scsi_id "$index_device")
    if [[ -z "${SCSI_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        local index_controller
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        
        # Imposta parametri controller
        set_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME" "virtio-scsi-pci"
        set_device_param "$index_controller" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
        
        # CREAZIONE IOThread se richiesto (come in VirtIO)
        if [[ "$iothread" == "true" ]]; then
            local index_iothread
            add_device index_iothread "$DEVICE_TYPE_IOTHREAD_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
            set_device_param "$index_controller" "$DEVICE_PARAM_IOTHREADINDEX_NAME" "$index_iothread"
        fi
        
        SCSI_CONTROLLER_ALLOCATIONS["$controller_id"]=1
    fi
    
    # Collega dispositivo al controller
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"
}

qemu_scsi_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local device_id=$(get_device_id "$index")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    
    # 1. Creazione drive (parte storage)
    declare -A drive_params_mapping=(
        ["$DEVICE_PARAM_DRIVE_FILE_NAME"]="file"
        ["$DEVICE_PARAM_DRIVE_FORMAT_NAME"]="format"
        ["$DEVICE_PARAM_DRIVE_CACHE_NAME"]="cache"
        ["$DEVICE_PARAM_DRIVE_DISCARD_NAME"]="discard"
        ["$DEVICE_PARAM_DRIVE_AIO_NAME"]="aio"
        ["$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"]="detect-zeroes"
    )
    local drive_opts=$(get_qemu_params "$index" drive_params_mapping)
    drive_opts="id=drive_$device_id,$drive_opts,if=none"
    a_ref+=("-drive" "$drive_opts")

    # 2. Recupera controller associato
    declare -A controller_search=([type]="$DEVICE_TYPE_CONTROLLER_NAME" [id]="$controller_id")
    local matches=($(find_devices_by_params controller_search))
    [[ ${#matches[@]} -ne 1 ]] && die "Controller $controller_id non trovato o duplicato"
    local index_controller=${matches[0]}

    # 3. Aggiungi controller se non già fatto
    if [[ -z "${QEMU_SCSI_CONTROLLER_ALREADY_ADDED[$controller_id]}" ]]; then
        local controller_opts="id=$controller_id"
        
        # Aggiungi IOThread se presente (come in VirtIO)
        local index_iothread=$(get_device_param "$index_controller" "$DEVICE_PARAM_IOTHREADINDEX_NAME" true)
        if [[ -n "$index_iothread" ]]; then
            local iothread_id=$(get_device_id "$index_iothread")
            a_ref+=("-object" "iothread,id=$iothread_id")
            controller_opts+=",iothread=$iothread_id"
        fi
        
        # Aggiungi code se specificato
        local queues=$(get_device_param "$index_controller" "$DEVICE_PARAM_QUEUES_NAME" true)
        [[ -n "$queues" ]] && controller_opts+=",num_queues=$queues"
        
        a_ref+=("-device" "virtio-scsi-pci,$controller_opts")
        QEMU_SCSI_CONTROLLER_ALREADY_ADDED["$controller_id"]=1
    fi

    # 4. Creazione dispositivo SCSI (parte hardware)
    local device_opts="drive=drive_$device_id"
    device_opts+=",id=scsi_$device_id"
    device_opts+=",bus=$controller_id.0"
    
    local rotation_rate=$(get_device_param "$index" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"
    
    a_ref+=("-device" "scsi-hd,$device_opts")
}