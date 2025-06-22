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
    
    log_trace " Configurazione controller NVME richiesta dal dispositivo #$index"
    
    # Ottieni parametri essenziali dal device manager
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local max_ioqpairs=$(get_device_param "$index" "$DEVICE_PARAM_MAXIOQPAIRS_NAME")
    
    # Recupera l'ID controller generato nella fase 1 di registrazione
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    
    # Genera un seriale univoco per il controller
    local serial=$(generate_nvme_serial)
    
    # Inizializza l'array di allocazione namespace per questo controller
    NVME_NS_ALLOCATIONS["$controller_id"]=""
    log_trace "    Serial: $serial"
    log_trace "    Max IO qpairs: $max_ioqpairs"
    log_trace "    Controller ID: $controller_id"
    
    # Aggiungi il dispositivo controller a QEMU
    a_ref+=(
        "-device"
        "$driver,id=$controller_id,serial=$serial,max_ioqpairs=$max_ioqpairs"
    )
}

nvme_attach_device() {
    local index=$1
    local -n a_ref=$2
    
    log_trace "  Configurazione NVMe per dispositivo #$index"
    
    # Ottieni parametri
    local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
    local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
    local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
    local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
    local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME" true)
    local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
    
    log_trace "    File: $file"
    log_trace "    Format: $format"
    log_trace "    ID: $id"
    log_trace "    Cache: $cache"
    log_trace "    Discard: $discard"
    log_trace "    Controller ID: $controller_id"
    log_trace "    [optional] aio: $aio"
    log_trace "    [optional] detect_zeroes: $detect_zeroes"
    
    # Assegnazione namespace automatica
    local ns_id=1
    local allocated_ns="${NVME_NS_ALLOCATIONS[$controller_id]}"
    
    # Trova il primo namespace libero (1-256)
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
    
    log_trace "  Namespace assegnato: $ns_id"
    log_trace "  Namespace allocati: ${NVME_NS_ALLOCATIONS[$controller_id]}"
    
    # Costruisci opzioni avanzate
    local advanced_options=""
    [[ -n "$aio" ]]           && advanced_options+=",aio=$aio"
    [[ -n "$detect_zeroes" ]] && advanced_options+=",detect-zeroes=$detect_zeroes"
    
    # Crea il drive e collega il namespace al controller
    a_ref+=(
        "-drive"
        "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
        "-device"
        "nvme-ns,drive=$id,nsid=$ns_id,bus=$controller_id"
    )
    
    log_debug "Dispositivo NVMe collegato con successo"
}