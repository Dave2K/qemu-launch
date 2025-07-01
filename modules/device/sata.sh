# File: modules/device/sata.sh
#!/bin/bash
# Gestione dispositivi SATA allineata a macOS/QEMU

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_SATA_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare le porte occupate
declare -gA SATA_PORT_ALLOCATIONS

generate_controller_sata_id() {
    local max_ports="$1"
    echo "sata_${max_ports}"
}

sata_attach_device() {
    local index_config=$1
    local index_device=$2
    
    log_trace "Configurazione dispositivo SATA (index=$index_config → $index_device)"

    # 1. Trasferimento parametri DRIVE e ROTATION RATE
    local params_requested=(
        "$DEVICE_PARAM_DRIVE_FILE_NAME"
        "$DEVICE_PARAM_DRIVE_FORMAT_NAME"
        "$DEVICE_PARAM_DRIVE_CACHE_NAME"
        "$DEVICE_PARAM_DRIVE_DISCARD_NAME"
        "$DEVICE_PARAM_DRIVE_AIO_NAME"
        "$DEVICE_PARAM_DRIVE_DETECTZEROS_NAME"
        "$DEVICE_PARAM_ROTATIONRATE_NAME"
        "$DEVICE_PARAM_DRIVE_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" params_requested

    # 2. Gestione parametri specifici SATA
    local max_ports=$(get_config_param "$index_config" "$DEVICE_PARAM_MAXPORTS_NAME" true)
    local port_requested=$(get_config_param "$index_config" "$DEVICE_PARAM_PORT_NAME" true)
    
    # Valori di default
    [[ -z "$max_ports" ]] && max_ports="6"
    [[ -z "$port_requested" ]] && port_requested="$DEVICE_VALUEPARAM_AUTO_NAME"

    # 3. Gestione controller
    local controller_id=$(generate_controller_sata_id "$max_ports")
    if [[ -z "${SATA_PORT_ALLOCATIONS[$controller_id]}" ]]; then
        local index_controller
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"
        
        # Imposta parametri controller
        set_device_param "$index_controller" "$DEVICE_PARAM_MAXPORTS_NAME" "$max_ports"
        
        # Inizializza porte
        SATA_PORT_ALLOCATIONS["$controller_id"]=""
    fi
    
    # 4. Assegna il controller al dispositivo
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERID_NAME" "$controller_id"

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
}

qemu_sata_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    local device_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    local port=$(get_device_param "$index" "$DEVICE_PARAM_PORT_NAME")
    local rotation_rate=$(get_device_param "$index" "$DEVICE_PARAM_ROTATIONRATE_NAME" true)
    
    # 1. Creazione DRIVE (parte storage)
    local drive_args=()
    qemu_drive_attach_device "$index" drive_args
    a_ref+=("${drive_args[@]}")

    # 2. Aggiungi CONTROLLER se non già fatto
    if [[ -z "${QEMU_SATA_CONTROLLER_ALREADY_ADDED[$controller_id]}" ]]; then
        a_ref+=("-device" "ich9-ahci,id=$controller_id")
        QEMU_SATA_CONTROLLER_ALREADY_ADDED["$controller_id"]=1
    fi

    # 3. Creazione dispositivo SATA (parte hardware)
    # SOLUZIONE: Rimosso prefisso "drive_" per allineare con qemu_drive_attach_device
    local device_opts="bus=${controller_id}.${port}"
    device_opts+=",drive=$device_id"  # <--- CORREZIONE CHIAVE
    device_opts+=",id=sata_$device_id"
    
    # Aggiungi rotation_rate se specificato
    [[ -n "$rotation_rate" ]] && device_opts+=",rotation_rate=$rotation_rate"
    
    a_ref+=("-device" "ide-hd,$device_opts")
}