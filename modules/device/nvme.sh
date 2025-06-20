#!/bin/bash
# File: modules/device/nvme.sh
# Gestione controller e dispositivi NVMe

# Array associativo globale per tracciare i namespace allocati
declare -gA NVME_NS_ALLOCATIONS

generate_nvme_serial() {
    local prefix="QMU"
    local timestamp=$(date +%s%N | cut -b1-13)
    local random=$(head /dev/urandom | tr -dc A-Z0-9 | head -c 8)
    echo "${prefix}${timestamp}${random}"
}

nvme_create_controller() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Creazione controller NVMe per dispositivo #$index"
    
    # Ottieni parametri
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local max_ioqpairs=$(get_device_param "$index" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
    # Genera un seriale univoco per il controller
    local serial=$(generate_nvme_serial)
    
    # Inizializza l'array di allocazione namespace
    NVME_NS_ALLOCATIONS["$id"]=""
    log_debug "  Serial: $serial"
    log_debug "  Max IO qpairs: $max_ioqpairs"
    log_debug "  Namespace supportati: 256"
    
    a_ref+=(
        "-device"
        "$driver,id=$id,max_ioqpairs=$max_ioqpairs,serial=$serial"
    )
}

nvme_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_debug "Collegamento dispositivo NVMe #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME")
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME")
    
    log_debug "  File: $file"
    log_debug "  Format: $format"
    log_debug "  Cache: $cache"
    log_debug "  Discard: $discard"
    log_debug "  AIO: $aio"
    log_debug "  Detect-zeroes: $detect_zeroes"
    
    # Assegnazione namespace automatica
    local ns_id=1
    local allocated_ns="${NVME_NS_ALLOCATIONS[$controller_id]}"
    
    # Trova il primo namespace libero
    for ((i=1; i<=256; i++)); do
        if [[ -z "$allocated_ns" ]] || [[ ! "$allocated_ns" =~ (^|,)$i(,|$) ]]; then
            ns_id=$i
            break
        fi
    done
    
    # Aggiorna la lista dei namespace allocati
    if [[ -z "$allocated_ns" ]]; then
        allocated_ns="$ns_id"
    else
        allocated_ns+=",$ns_id"
    fi
    NVME_NS_ALLOCATIONS["$controller_id"]="$allocated_ns"
    
    log_debug "  Namespace assegnato: $ns_id"
    log_debug "  Namespace allocati: ${NVME_NS_ALLOCATIONS[$controller_id]}"
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    advanced_options+=",aio=$aio"
    advanced_options+=",detect-zeroes=$detect_zeroes"
    
    # CORREZIONE CHIAVE: usare il controller ID senza ".0" per il bus
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "nvme-ns,drive=$id,bus=$controller_id,namespace=$ns_id"  # Rimosso ".0" dal bus
    )
}