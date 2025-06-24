# #!/bin/bash
# # File: modules/device/sata.sh
# # Gestione controller e dispositivi SATA con tracciamento porte

# declare -gA SATA_PORT_ALLOCATIONS

# sata_create_controller() {
#     local index=$1
#     local -n a_ref=$2
    
#     log_trace "  Configurazione controller SATA richiesta dal dispositivo #$index"
    
#     # Ottieni parametri
#     local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
#     local max_ports=$(get_device_param "$index" "$DEVICE_PARAM_MAXPORTS_NAME")
#     local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
#     local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
    
#     log_trace "    Driver: $driver"
#     log_trace "    Max ports: $max_ports"
#     log_trace "    ID: $id"
#     log_trace "    Controller ID: $controller_id"
    
#     # Inizializza porte
#     local port_statuses
#     for ((i=0; i<max_ports; i++)); do
#         port_statuses+="false,"
#     done
#     SATA_PORT_ALLOCATIONS["$controller_id"]="${port_statuses%,}"
#     log_trace "    Porte inizializzate: ${SATA_PORT_ALLOCATIONS[$controller_id]}"
    
#     a_ref+=(
#         "-device"
#         "$driver,id=$controller_id"
#     )
# }

# sata_attach_device() {
#     local index=$1
#     local -n a_ref=$2
    
#     log_trace "  Configurazione SATA per dispositivo #$index"
    
#     # Recupera parametri
#     local file=$(get_device_param "$index" "$DEVICE_PARAM_FILE_NAME")
#     local format=$(get_device_param "$index" "$DEVICE_PARAM_FORMAT_NAME")
#     local cache=$(get_device_param "$index" "$DEVICE_PARAM_CACHE_NAME")
#     local discard=$(get_device_param "$index" "$DEVICE_PARAM_DISCARD_NAME")
#     local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
#     local controller_id=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERID_NAME")
#     local port=$(get_device_param "$index" "$DEVICE_PARAM_PORT_NAME")
#     local aio=$(get_device_param "$index" "$DEVICE_PARAM_AIO_NAME" true)
#     local detect_zeroes=$(get_device_param "$index" "$DEVICE_PARAM_DETECTZEROS_NAME" true)
#     local max_ports=$(get_device_param "$index" "$DEVICE_PARAM_MAXPORTS_NAME")
    
#     log_trace "    File: $file"
#     log_trace "    Format: $format"
#     log_trace "    Cache: $cache"
#     log_trace "    Discard: $discard"
#     log_trace "    ID: $id"
#     log_trace "    Controller ID: $controller_id"
#     log_trace "    Port: $port"
#     log_trace "    [optional] AIO: $aio"
#     log_trace "    [optional] Detect-zeroes: $detect_zeroes"
#     log_trace "    Max ports: $max_ports"
    
#     # Recupera stato porte
#     local port_statuses="${SATA_PORT_ALLOCATIONS[$controller_id]}"
#     [[ -z "$port_statuses" ]] && { log_error "Stato porte non trovato per controller $controller_id; die; }"
    
#     IFS=',' read -ra ports <<< "$port_statuses"
    
#     # Gestione porta automatica
#     if [[ "$port" == "$DEVICE_VALUEPARAM_AUTO_NAME" ]]; then
#         port=""
#         for i in "${!ports[@]}"; do
#             if [[ "${ports[$i]}" == "false" ]]; then
#                 port=$i
#                 ports[$i]="true"
#                 log_debug "  Auto-port: assegnata porta $i"
#                 break
#             fi
#         done
        
#         if [[ -z "$port" ]]; then
#             log_error "Nessuna porta libera disponibile sul controller $controller_id"
#             die 
#         fi
#     else
#         # Validazione porta
#         if ! [[ "$port" =~ ^[0-9]+$ ]]; then
#             log_error "Porta non numerica: $port"
#             die
#         fi
        
#         if (( port < 0 || port >= max_ports )); then
#             log_error "Porta $port fuori range (0-$((max_ports-1)))"
#             die
#         fi
        
#         if [[ "${ports[$port]}" == "true" ]]; then
#             log_error "Porta $port già occupata sul controller $controller_id"
#             die
#         fi
        
#         ports[$port]="true"
#     fi
    
#     # Aggiorna stato porte
#     SATA_PORT_ALLOCATIONS["$controller_id"]=$(IFS=','; echo "${ports[*]}")
#     log_trace "    Stato porte aggiornato: ${SATA_PORT_ALLOCATIONS[$controller_id]}"
    
#     # Opzioni avanzate
#     local advanced_options=""
#     [[ -n "$aio" ]] && advanced_options+=",aio=$aio"
#     [[ -n "$detect_zeroes" ]] && advanced_options+=",detect-zeroes=$detect_zeroes"
    
#     a_ref+=(
#         "-drive"
#         "file=$file,if=none,format=$format,id=$id,cache=$cache,discard=$discard$advanced_options"
#         "-device"
#         "ide-hd,drive=$id,bus=$controller_id.$port"
#     )
# }
