# File: modules/misc.sh

# Verifica ambiente di lavoro
check_environment() {
    log_operation "Verifica ambiente e permessi ..."

    log_debug " > Directory di lavoro: $WORKSPACE_PATH"
    if [[ ! -d "$WORKSPACE_PATH" ]]; then
        log_error "Directory di lavoro inesistente!"
        die
    fi
    cd "$WORKSPACE_PATH" || exit

    log_debug "Directory verificata"

    # Verifica gruppo KVM
    if ! groups | grep -q '\bkvm\b'; then
        log_debug "L'utente $(whoami) non è nel gruppo kvm"
        
        # Verifica se il gruppo esiste
        if ! getent group kvm >/dev/null; then
            log_error "Il gruppo kvm non esiste nel sistema!"
            log_error "Installare i pacchetti KVM: sudo apt install qemu-kvm libvirt-daemon-system"
            die
        fi
        
        log_operation "Per aggiungerti al gruppo: sudo usermod -aG kvm $(whoami)"
        log_error "Dopodiché RIAVVIARE IL SISTEMA"
        die
    fi
    log_debug "Verificato gruppo kvm: utente nel gruppo"
    
    log_success "Completata verifica ambiente e permessi"
}

# Pulizia finale
cleanup_all() {
    log_operation "Pulizia finale ..."
    
    # Termina eventuali processi QEMU rimasti
    if [ -f "$QEMU_PID_PATHFILE" ]; then
        local qemu_pid=$($SUDO_CMD cat "$QEMU_PID_PATHFILE")
        if $SUDO_CMD kill -0 $qemu_pid 2>/dev/null; then
            log_debug "Terminazione processo QEMU (PID: $qemu_pid)"
            $SUDO_CMD kill $qemu_pid
            sleep 1
        fi
        log_debug "Rimozione file QEMU PID: QEMU_PID_PATHFILE"
        $SUDO_CMD rm -f "$QEMU_PID_PATHFILE"
    fi
    
    cleanup_hugepages # tenere questo ordine
    cleanup_virtiofsd
    cleanup_swtpm
    
    echo "cat /proc/sys/vm/nr_hugepages"
    cat /proc/sys/vm/nr_hugepages

    log_success "Pulizia finale completata"
}

function check_kvm_perms() {
    [ -w "/dev/kvm" ] && return 0
    log_warn "Permessi KVM insufficienti"
    return 1
}

function fix_kvm_perms() {
    sudo chown root:kvm /dev/kvm
    sudo chmod 0660 /dev/kvm
    log_success "Permessi KVM corretti"
}

# converte una stringa con G B K in kb
convert_to_kb() {
    local val="${1}"
    local num unit
    num=$(echo "$val" | grep -Eo '^[0-9]+')
    unit=$(echo "$val" | grep -Eo '[kKmMgG]$' | tr '[:upper:]' '[:lower:]')

    case "$unit" in
        k) echo "$num" ;;
        m) echo $((num * 1024)) ;;
        g) echo $((num * 1024 * 1024)) ;;
        *) 
            log_error "convert_to_kb fallita ! unità sconosciuta: $unit valori accettati: K M G"
            die
             ;;
    esac
}
# converte da kb a mb
kb_to_mb() {
    local kb="$1"
    echo $((kb / 1024))
}
# converte da kb a gb
kb_to_gb() {
    local kb="$1"
    echo $((kb / 1024 / 1024))
}

# uso: total_vcpus=$(get_total_vcpus)
get_total_vcpus() {
  local cores="${VM_SMP_CORES:-1}"
  local threads="${VM_SMP_THREADS:-1}"
  local sockets="${VM_SMP_SOCKETS:-1}"
  echo $(( cores * threads * sockets ))
}

# Funzione per verificare se un file esiste
device_file_exists() {
    local file=$1
    [[ -f "$file" ]] && return 0 || return 1
}

# Funzione per verificare se un file è scrivibile
device_file_writable() {
    local file=$1
    [[ -w "$file" ]] && return 0 || return 1
}

# Funzione di utilità: mostra in modo leggibile tutte le info nell'array associativo
function show_host_info() {
    log_info "=== Informazioni Sistema Operativo ==="
    log_info "Sistema  : $(get_os_name)"
    log_info "Versione : $(get_os_version)"
    log_info "Famiglia : $(get_os_family)"
    log_info "Codename : $(get_os_codename)"
    log_info ""

    log_debug "=== Hardware Passthrough Info ==="
    for key in $(printf "%s\n" "${!HOST_INFO[@]}" | sort); do
        # Evita duplicazione delle info OS già mostrate
        if [[ "$key" =~ ^os_(name|version|family|codename)$ ]]; then
            continue
        fi
        log_debug "$key:"
        # printf "%s\n" "${HOST_INFO[$key]}" | sed 's/^/  /'
        while IFS= read -r line; do
            log_debug "  $line"
        done <<< "${HOST_INFO[$key]}"
        log_debug ""
    done
}

function show_vm_info() {
    log_operation "=== CONFIGURAZIONE FINALE ==="
    log_info "Nome VM: $VM_NAME"
    log_info "Platform; $VM_OS_TYPE" 
    log_info "vCPUs: $(get_total_vcpus), $VM_SMP_CORES core, $VM_SMP_THREADS thread, $VM_SMP_SOCKETS socket"

    local mem_kb_allocated=$(convert_to_kb "$VM_MEMORY_ALLOCATED")
    local mem_mb_allocated=$(kb_to_mb "$mem_kb_allocated")
    if [[ "$HUGEPAGES_ENABLED" == "true" ]]; then
        log_info "HUGEPAGES_ALLOCATION_SUCCESS=$HUGEPAGES_ALLOCATION_SUCCESS"
        if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" == "true" ]]; then
            local mem_kb_request=$(convert_to_kb "$VM_MEMORY_REQUEST")
            local mem_mb_request=$(kb_to_mb "$mem_kb_request")
            log_info "Memoria richiesta: $mem_mb_request Mb"        
            local percent_allocated=$(echo "scale=2; 100 * $mem_kb_allocated / $mem_kb_request" | bc)
            log_info "Memoria allocata $percent_allocated%: $mem_mb_allocated Mb ($HUGEPAGES_PAGES_ALLOCATED pagine da $HUGEPAGES_PAGE_SIZE_KB kb)"
        else
            log_info "Memoria allocata: $mem_mb_allocated Mb"
        fi
    else
        log_info "Memoria allocata: $mem_mb_allocated Mb"
    fi
    
    log_info "SWTPM_ENABLED: $SWTPM_ENABLED"
    log_info "VIRTIOFS_ENABLED: $VIRTIOFS_ENABLED"
    log_info "VM_HAS_VIRTIO: $VM_HAS_VIRTIO"
    
    log_info ""
    log_operation "Dispositivi collegati $(get_device_count) : "
    for dtype in "${VM_DEVICE_TYPES_SUPPORTED[@]}"; do
        local count
        count=$(get_device_count_by_type "$dtype")
        log_info "  $dtype: $count"
    done

    log_operation "Utilizzo : "
    # da cocnludere per i prossimi options
    log_info "Per monitor:"
    log_info "  $SUDO_CMD nc -U ${QEMU_MONITOR_SOCKET_PATHFILE}"
    log_info "  $SUDO_CMD socat - UNIX-CONNECT:${QEMU_MONITOR_SOCKET_PATHFILE}"
    log_info "Per qmp:"
    log_info "  $SUDO_CMD nc -U ${QEMU_QMP_SOCKET_PATHFILE}"
    log_info "  $SUDO_CMD socat - UNIX-CONNECT:${QEMU_QMP_SOCKET_PATHFILE}"
    log_info "Per spice: remote-viewer spice://127.0.0.1:$SPICE_PORT"
    
    log_debug "Per controllare le pagine allocate"
    log_debug "  cat /proc/sys/vm/nr_hugepages"
    log_debug "Per disabilitare tutte le HugePages"
    log_debug "  echo 0 | sudo tee /proc/sys/vm/nr_hugepages > /dev/null"
}

format_args() {
    for arg in "$@"; do
        if [[ "$arg" =~ [[:space:]\&\|\;\>\<\(\)\$\`\"\'\\] ]]; then
            # Escape eventuali " e \ all'interno dell'argomento
            arg="${arg//\\/\\\\}"
            arg="${arg//\"/\\\"}"
            printf '"%s" ' "$arg"
        else
            printf '%s ' "$arg"
        fi
    done
    echo
}

# # Funzione di default per valori mancanti
# default() {
#     local default_value="$1"
#     read -r input
#     [[ -n "$input" ]] && echo "$input" || echo "$default_value"
# }


log_array_vm() {
    local -n assoc_array="$1"
    local sep="${VM_CONFIG_CHAR_SEPARATOR:-::}"
    local last_prefix=""

    local sorted_keys
    sorted_keys=$(for key in "${!assoc_array[@]}"; do
        # Estraggo prefisso e suffix usando il separatore dinamico
        prefix="${key%%${sep}*}"
        suffix="${key#*${sep}}"
        printf "%08d%s%s%s%s\n" "$prefix" "$sep" "$suffix" "$sep" "$key"
    done | sort | awk -F"$sep" '{ print $NF }')

    while IFS= read -r key; do
        current_prefix="${key%%${sep}*}"
        if [[ "$current_prefix" != "$last_prefix" ]]; then
            log_trace ""
            last_prefix="$current_prefix"
        fi
        # Qui stampiamo chiave e valore
        log_trace "  $key = ${assoc_array[$key]}"
    done <<< "$sorted_keys"
}

