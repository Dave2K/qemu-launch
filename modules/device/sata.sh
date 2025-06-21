#!/bin/bash
# File: modules/device/sata.sh
# Gestione controller e dispositivi SATA con tracciamento porte

# Array associativo globale per tracciare le porte allocate
# Formato: SATA_PORT_ALLOCATIONS["controller_id"]="port0_allocated,port1_allocated,..."
declare -gA SATA_PORT_ALLOCATIONS

sata_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Creazione controller SATA per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local max_ports=$(get_device_param "$index" "$DEVICE_PARAM_MAXPORTS_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local iothread=$(get_device_param "$index" "$DEVICE_PARAM_IOTHREAD_NAME")
    
    log_trace "  Driver: $driver"
    log_trace "  Max ports: $max_ports"
    log_trace "  ID: $id"
    log_trace "  Iothread: $iothread"
    
    # Inizializza l'array di allocazione porte per questo controller
    local port_statuses
    for ((i=0; i<max_ports; i++)); do
        port_statuses+="false,"
    done
    SATA_PORT_ALLOCATIONS["$id"]="${port_statuses%,}"
    log_trace "  Porte inizializzate: ${SATA_PORT_ALLOCATIONS[$id]}"
    
    # Creazione iothread se necessario
    local iothread_option=""
    if [[ "$iothread" == "true" ]]; then
        local iothread_id="iothread_$id"
        a_ref+=(
            "-object" "iothread,id=$iothread_id"
        )
        iothread_option=",iothread=$iothread_id"
    fi
    
    a_ref+=(
        "-device"
        "$driver,id=$id$iothread_option"
    )
}

sata_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Collegamento dispositivo SATA #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local port=$(get_device_param "$index" "$DEVICE_PARAM_PORT_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME")
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME")
    local max_ports=$(get_device_param "$index" "$DEVICE_PARAM_MAXPORTS_NAME")
    
    log_trace "  File: $file"
    log_trace "  Format: $format"
    log_trace "  Cache: $cache"
    log_trace "  Discard: $discard"
    log_trace "  ID: $id"
    log_trace "  Controller ID: $controller_id"
    log_trace "  Port: $port"
    log_trace "  AIO: $aio"
    log_trace "  Detect-zeroes: $detect_zeroes"
    log_trace "  Max ports: $max_ports"
    
    # Recupera lo stato delle porte per questo controller
    local port_statuses="${SATA_PORT_ALLOCATIONS[$controller_id]}"
    IFS=',' read -ra ports <<< "$port_statuses"
    
    # Gestione porta automatica
    if [[ "$port" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
        port=""
        # Trova la prima porta libera
        for i in "${!ports[@]}"; do
            if [[ "${ports[$i]}" == "false" ]]; then
                port=$i
                ports[$i]="true"
                log_debug "  Auto-port: assegnata porta $i"
                break
            fi
        done
        
        if [[ -z "$port" ]]; then
            die "Nessuna porta libera disponibile sul controller $controller_id"
        fi
    else
        # Verifica se la porta specificata è valida
        if ! [[ "$port" =~ ^[0-9]+$ ]]; then
            die "Porta non numerica: $port"
        fi
        
        if (( port < 0 || port >= max_ports )); then
            die "Porta $port fuori range (0-$((max_ports-1)))"
        fi
        
        if [[ "${ports[$port]}" == "true" ]]; then
            die "Porta $port già occupata sul controller $controller_id"
        fi
        
        ports[$port]="true"
        log_debug "  Porta specificata: $port"
    fi
    
    # Aggiorna lo stato delle porte
    SATA_PORT_ALLOCATIONS["$controller_id"]=$(IFS=','; echo "${ports[*]}")
    log_debug "  Stato porte aggiornato: ${SATA_PORT_ALLOCATIONS[$controller_id]}"
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    advanced_options+=",aio=$aio"
    advanced_options+=",detect-zeroes=$detect_zeroes"
    
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "ide-hd,drive=$id,bus=$controller_id.$port"
    )
}