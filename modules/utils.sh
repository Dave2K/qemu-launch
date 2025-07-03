# Riparazione automatica permessi (non interattiva, usata da altre funzioni)
fix_kvm_perms() {
    log_operation "Tentativo di riparazione automatica permessi ..."
    
    # 1. /dev/kvm
    if [[ -e /dev/kvm ]]; then
        sudo chown root:kvm /dev/kvm 2>/dev/null && log_debug "Permessi /dev/kvm corretti"
        sudo chmod 0660 /dev/kvm 2>/dev/null
    fi
    
    # 2. Hugepages
    if [[ "$HUGEPAGES_ENABLED" == "true" ]]; then
        sudo mkdir -p /dev/hugepages 2>/dev/null
        sudo chown root:kvm /dev/hugepages 2>/dev/null && log_debug "Permessi /dev/hugepages corretti"
        sudo chmod 0770 /dev/hugepages 2>/dev/null
    fi
    
    # 3. Workspace
    sudo chown -R $USER:$USER "$WORKSPACE_PATH" 2>/dev/null && log_debug "Permessi workspace corretti"
    chmod 755 "$WORKSPACE_PATH" 2>/dev/null
    
    # 4. USB devices: temporary fix
    if [[ -d /dev/bus/usb ]]; then
        sudo chmod 0666 /dev/bus/usb/*/* 2>/dev/null && log_debug "Permessi USB temporanei impostati"
    fi
    
    # 5. USB permanent fix
    local udev_rules_dir="/etc/udev/rules.d"
    local udev_rule_file="${udev_rules_dir}/99-usb.rules"
    if [[ ! -f "$udev_rule_file" ]]; then
        echo 'SUBSYSTEM=="usb", MODE="0660", GROUP="kvm"' | sudo tee "$udev_rule_file" >/dev/null
        sudo udevadm control --reload-rules
        sudo udevadm trigger
        log_debug "Regola udev per USB creata e applicata"
    fi
    
    # 6. Inform user about group membership
    if ! groups | grep -q '\bkvm\b'; then
        log_warn "⚠️  ATTENZIONE: L'utente $USER non è nel gruppo kvm"
        log_warn "Per rendere effettiva la regola USB, esegui:"
        log_warn "  sudo usermod -aG kvm $USER"
        log_warn "e poi esegui il logout e login."
    fi
    
    log_success "Riparazione automatica completata"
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
            log_error "convert_to_kb fallita! Unità sconosciuta: $unit valori accettati: K M G"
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
    echo $((cores * threads * sockets))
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
