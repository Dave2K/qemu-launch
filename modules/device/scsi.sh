#!/bin/bash
# File: modules/device/scsi.sh
# Gestione dispositivi SCSI

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_SCSI_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA SCSI_CONTROLLER_ALLOCATIONS

generate_controller_scsi_id() {
    local index_config=$1
    local index_device=$2
    local type_device=$(get_device_type "$index_device")    
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME")
    
    echo $(generate_controller_id "${type_device}" "${profile}_${queues}")
}

scsi_attach_device() {
    local index_config=$1
    local index_device=$2

    # Trasferimento SOLO parametri drive (rimossi queues e iothread)
    local drive_params_requested=(
        "$DEVICE_PARAM_FILE_NAME"
        "$DEVICE_PARAM_FORMAT_NAME"
        "$DEVICE_PARAM_CACHE_NAME"
        "$DEVICE_PARAM_DISCARD_NAME"
        "$DEVICE_PARAM_AIO_NAME"
        "$DEVICE_PARAM_DETECTZEROS_NAME"
        "$DEVICE_PARAM_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" drive_params_requested

    # Parametri specifici SCSI (solo per controller)
    local queues=$(get_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" true)
    local iothread=$(get_config_param "$index_config" "$DEVICE_PARAM_IOTHREAD_NAME" true)
    local rotation_rate=$(get_config_param "$index_config" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    
    # Gestione automatica delle code
    if [[ "$queues" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        queues=$((VM_SMP_CORES > 4 ? 4 : VM_SMP_CORES))
        set_config_param "$index_config" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
    fi

    # Gestione controller
    local controller_id=$(generate_controller_scsi_id "$index_config" "$index_device")
    local index_controller
    
    if [[ -z "${SCSI_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        # Controller nuovo - creazione
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        
        # Imposta parametri controller
        set_device_param "$index_controller" "$DEVICE_PARAM_QUEUES_NAME" "$queues"
        
        # CREAZIONE IOThread se richiesto
        if [[ "$iothread" == "true" ]]; then
            local index_iothread
            add_device index_iothread "$DEVICE_TYPE_IOTHREAD_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME"
            set_device_param "$index_controller" "$DEVICE_PARAM_IOTHREADINDEX_NAME" "$index_iothread"
        fi
        
        # Memorizza indice controller
        SCSI_CONTROLLER_ALLOCATIONS["$controller_id"]="$index_controller"
    else
        # Controller esistente - recupera indice
        index_controller="${SCSI_CONTROLLER_ALLOCATIONS[$controller_id]}"
    fi
    
    # Collega dispositivo al controller
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
    
    # Imposta SOLO parametro rotation_rate per il dispositivo
    set_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" "$rotation_rate"
}

qemu_scsi_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local device_id=$(get_device_id "$index")
    
    # Parametri drive essenziali con if=none
    local scsi_args
    qemu_drive_attach_device "$index" scsi_args
    a_ref+=("${scsi_args[@]}")

    local index_controller=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_id "$index_controller")
    
    # Aggiungi controller se non già fatto
    if [[ -z "${QEMU_SCSI_CONTROLLER_ALREADY_ADDED[$controller_id]}" ]]; then
        local controller_opts="id=$controller_id"
        
        # Aggiungi IOThread se presente
        local index_iothread=$(get_device_param "$index_controller" "$DEVICE_PARAM_IOTHREADINDEX_NAME" true)
        if [[ -n "$index_iothread" ]]; then
            iothread_id=$(get_device_id "$index_iothread")
            a_ref+=("-object" "iothread,id=$iothread_id")
            controller_opts+=",iothread=$iothread_id"
        fi
        
        # Aggiungi code se specificato
        local queues=$(get_device_param "$index_controller" "$DEVICE_PARAM_QUEUES_NAME" true)
        [[ -n "$queues" ]] && controller_opts+=",num_queues=$queues"
        
        a_ref+=("-device" "virtio-scsi-pci,$controller_opts")
        QEMU_SCSI_CONTROLLER_ALREADY_ADDED["$controller_id"]=1
    fi

    # Creazione dispositivo SCSI
    local device_opts="drive=$device_id"
    device_opts+=",id=$device_id"
    device_opts+=",bus=$controller_id.0"
    
    # SOLO parametro rotation_rate per dispositivo
    local rotation_rate=$(get_device_param "$index" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"
    
    a_ref+=("-device" "scsi-hd,$device_opts")
}