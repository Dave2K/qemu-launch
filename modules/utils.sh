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
    
    # Non modificare in blocco i permessi di tutti i dispositivi USB:
    # le autorizzazioni vanno configurate con regole udev specifiche.
    # 4. Inform user about group membership
    if ! groups | grep -q '\bkvm\b'; then
        log_warn "⚠️  ATTENZIONE: L'utente $USER non è nel gruppo kvm"
        log_warn "Per utilizzare il passthrough USB, aggiungi l’utente al gruppo kvm:"
        log_warn "  sudo usermod -aG kvm $USER"
        log_warn "e poi esegui il logout e login."
    fi
    
    log_success "Riparazione automatica completata"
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

