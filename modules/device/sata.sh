#!/bin/bash
# File: modules/device/sata.sh
# Gestione dispositivi SATA

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_SATA_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA SATA_CONTROLLER_ALLOCATIONS

# Array associativo globale per tracciare le porte occupate
declare -gA SATA_PORT_ALLOCATIONS

generate_controller_sata_id() {
    local index_config=$1
    local index_device=$2
    
    # Ottieni parametri essenziali
    local profile=$(get_device_param "$index_device" "$DEVICE_PARAM_PROFILE_NAME")
    local max_ports=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXPORTS_NAME" true)
    
    # Genera ID univoco basato su tipo, profilo e max_ports
    echo $(generate_controller_id "$DEVICE_TYPE_SATA_NAME" "${profile}_${max_ports}")
}

sata_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "Configurazione dispositivo SATA (index=$index_config → $index_device)"

    # 1. Trasferimento parametri DRIVE
    local params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" params_requested

    # 2. Gestione parametri specifici SATA
    local max_ports=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXPORTS_NAME" true)
    local port_requested=$(get_config_param "$index_config" "$DEVICE_PARAM_PORT_NAME" true)
    local rotation_rate=$(get_config_param "$index_config" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    
    # 3. Gestione controller
    local controller_id=$(generate_controller_sata_id "$index_config" "$index_device")
    local index_controller
    
    if [[ -z "${SATA_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        # Controller nuovo - creazione
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        
        # Imposta parametri controller
        set_device_param "$index_controller" "$DEVICE_PARAM_MAXPORTS_NAME" "$max_ports"
        
        # Inizializza porte
        SATA_PORT_ALLOCATIONS["$controller_id"]=""
        SATA_CONTROLLER_ALLOCATIONS["$controller_id"]="$index_controller"
    else
        # Recupera controller esistente
        index_controller="${SATA_CONTROLLER_ALLOCATIONS[$controller_id]}"
    fi
    
    # 4. Assegna il controller al dispositivo
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"

    # 5. Gestione porta automatica
    if [[ "$port_requested" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        # Trova la prima porta libera
        for ((port=0; port<max_ports; port++)); do
            if [[ ! "${SATA_PORT_ALLOCATIONS[$controller_id]}" =~ (^|,)$port(,|$) ]]; then
                port_requested=$port
                SATA_PORT_ALLOCATIONS["$controller_id"]+=",$port_requested"
                break
            fi
        done
        
        if [[ -z "$port_requested" ]]; then
            log_error "Nessuna porta disponibile per il controller SATA $controller_id"
            die
        fi
    else
        # Verifica se la porta è disponibile
        if [[ "${SATA_PORT_ALLOCATIONS[$controller_id]}" =~ (^|,)$port_requested(,|$) ]]; then
            log_error "Porta $port_requested già occupata per il controller SATA $controller_id"
            die
        fi
        SATA_PORT_ALLOCATIONS["$controller_id"]+=",$port_requested"
    fi

    set_device_param "$index_device" "$DEVICE_PARAM_PORT_NAME" "$port_requested"
    
    # 6. Imposta rotation rate se specificato
    if [[ -n "$rotation_rate" ]]; then
        set_device_param "$index_device" "$DEVICE_PARAM_ROTATIONRATE_NAME" "$rotation_rate"
    fi
}

qemu_sata_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local device_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local index_controller=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_id "$index_controller")
    local port=$(get_device_param "$index" "$DEVICE_PARAM_PORT_NAME")
    local rotation_rate=$(get_device_param "$index" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    
    # 1. Creazione DRIVE (parte storage)
    local drive_args=()
    qemu_drive_attach_device "$index" drive_args
    a_ref+=("${drive_args[@]}")

    # 2. Aggiungi CONTROLLER se non già fatto
    if [[ -z "${QEMU_SATA_CONTROLLER_ALREADY_ADDED[$controller_id]}" ]]; then
        local max_ports=$(get_device_param "$index_controller" "$DEVICE_PARAM_MAXPORTS_NAME" true)
        local controller_opts="id=$controller_id"
        
        # AHCI non supporta max_ports come parametro
        a_ref+=("-device" "ich9-ahci,$controller_opts")
        QEMU_SATA_CONTROLLER_ALREADY_ADDED["$controller_id"]=1
    fi

    # 3. Creazione dispositivo SATA (parte hardware)
    local device_opts="bus=${controller_id}.${port}"
    device_opts+=",drive=$device_id"
    device_opts+=",id=sata_$device_id"
    
    # Aggiungi rotation_rate se specificato
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"
    
    a_ref+=("-device" "ide-hd,$device_opts")
}