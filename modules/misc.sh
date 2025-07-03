#!/bin/bash
# File: modules/misc.sh
# Descrizione: Funzioni di utilità generale e verifica ambiente con interattività

# Verifica ambiente di lavoro con opzione interattiva
check_environment() {
    log_operation "Verifica ambiente e permessi ..."
    
    local fix_applied=false
    local issues_found=false
    
    # 1. Verifica gruppo KVM
    local kvm_group_ok=true
    if ! groups | grep -q '\bkvm\b'; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: L'utente $(whoami) non è nel gruppo kvm"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  1. Aggiungi l'utente al gruppo kvm:"
        echo "     sudo usermod -aG kvm $(whoami)"
        echo "  2. Riloggati o esegui:"
        echo "     newgrp kvm"
        echo "  3. Verifica con:"
        echo "     groups | grep kvm"
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi aggiungere l'utente al gruppo kvm ora? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo usermod -aG kvm $(whoami)
            echo "✅ Utente aggiunto al gruppo kvm!"
            echo "Per rendere effettivo, esegui: newgrp kvm o riloggati"
            kvm_group_ok=true
            fix_applied=true
        else
            kvm_group_ok=false
        fi
    else
        log_debug "Verificato gruppo kvm: utente nel gruppo"
    fi
    
    # 2. Verifica permessi /dev/kvm
    local kvm_device_ok=true
    if [[ ! -e /dev/kvm ]]; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Dispositivo /dev/kvm non trovato"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  1. Verifica che i moduli kernel siano caricati:"
        echo "     sudo modprobe kvm"
        echo "  2. Verifica che la virtualizzazione sia abilitata nel BIOS/UEFI"
        echo "===================================================================="
        echo
        kvm_device_ok=false
    elif [[ ! -r /dev/kvm ]] || [[ ! -w /dev/kvm ]]; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Permessi insufficienti su /dev/kvm"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chown root:kvm /dev/kvm"
        echo "  sudo chmod 0660 /dev/kvm"
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi correggere automaticamente i permessi? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown root:kvm /dev/kvm
            sudo chmod 0660 /dev/kvm
            kvm_device_ok=true
            fix_applied=true
            echo "✅ Permessi /dev/kvm corretti!"
        else
            kvm_device_ok=false
        fi
    else
        log_debug "Permessi /dev/kvm verificati"
    fi
    
    # 3. Verifica permessi hugepages (se abilitati)
    local hugepages_ok=true
    if [[ "$HUGEPAGES_ENABLED" == "true" ]]; then
        if [[ ! -d /dev/hugepages ]]; then
            issues_found=true
            echo
            echo "===================================================================="
            echo "⚠️  ATTENZIONE: Directory /dev/hugepages non trovata"
            echo "--------------------------------------------------------------------"
            echo "Per risolvere:"
            echo "  sudo mkdir -p /dev/hugepages"
            echo "===================================================================="
            echo
            
            read -n1 -p "Vuoi creare la directory? (s/n): " answer
            echo
            if [[ "$answer" == "s" ]]; then
                sudo mkdir -p /dev/hugepages
                hugepages_ok=true
                fix_applied=true
                echo "✅ Directory /dev/hugepages creata!"
            else
                hugepages_ok=false
            fi
        elif [[ ! -w /dev/hugepages ]]; then
            issues_found=true
            echo
            echo "===================================================================="
            echo "⚠️  ATTENZIONE: Permessi insufficienti su /dev/hugepages"
            echo "--------------------------------------------------------------------"
            echo "Per risolvere:"
            echo "  sudo chown root:kvm /dev/hugepages"
            echo "  sudo chmod 0770 /dev/hugepages"
            echo "===================================================================="
            echo
            
            read -n1 -p "Vuoi correggere automaticamente i permessi? (s/n): " answer
            echo
            if [[ "$answer" == "s" ]]; then
                sudo chown root:kvm /dev/hugepages
                sudo chmod 0770 /dev/hugepages
                hugepages_ok=true
                fix_applied=true
                echo "✅ Permessi /dev/hugepages corretti!"
            else
                hugepages_ok=false
            fi
        else
            log_debug "Permessi /dev/hugepages verificati"
        fi
    fi
    
    # 4. Verifica permessi workspace
    local workspace_ok=true
    if [[ ! -d "$WORKSPACE_PATH" ]]; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Directory di lavoro non trovata: $WORKSPACE_PATH"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  mkdir -p \"$WORKSPACE_PATH\""
        echo "  chmod 755 \"$WORKSPACE_PATH\""
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi creare la directory? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            mkdir -p "$WORKSPACE_PATH"
            chmod 755 "$WORKSPACE_PATH"
            workspace_ok=true
            fix_applied=true
            echo "✅ Directory workspace creata!"
        else
            workspace_ok=false
        fi
    elif [[ ! -w "$WORKSPACE_PATH" ]]; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Permessi insufficienti sulla directory: $WORKSPACE_PATH"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chown $USER:$USER \"$WORKSPACE_PATH\""
        echo "  chmod 755 \"$WORKSPACE_PATH\""
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi correggere automaticamente i permessi? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown -R $USER:$USER "$WORKSPACE_PATH"
            chmod 755 "$WORKSPACE_PATH"
            workspace_ok=true
            fix_applied=true
            echo "✅ Permessi workspace corretti!"
        else
            workspace_ok=false
        fi
    else
        log_debug "Permessi directory di lavoro verificati"
    fi
    
    # 5. Verifica supporto virtualizzazione CPU
    local cpu_virt_ok=true
    if ! grep -Eq 'svm|vmx' /proc/cpuinfo; then
        issues_found=true
        echo
        echo "===================================================================="
        echo "❌ ERRORE CRITICO: Virtualizzazione CPU non abilitata nel BIOS/UEFI!"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  1. Riavvia il computer ed entra nel BIOS/UEFI"
        echo "  2. Abilita le opzioni di virtualizzazione (VT-x/AMD-V)"
        echo "  3. Salva le impostazioni e riavvia"
        echo "===================================================================="
        echo
        cpu_virt_ok=false
    else
        log_debug "Supporto virtualizzazione CPU verificato"
    fi
    
    # 6. Verifica finale
    if ! $kvm_group_ok || ! $kvm_device_ok || ! $hugepages_ok || ! $workspace_ok || ! $cpu_virt_ok; then
        echo
        echo "================================================================"
        echo "❌ PROBLEMI RILEVATI:"
        [[ ! $kvm_group_ok ]] && echo " - Utente non nel gruppo kvm"
        [[ ! $kvm_device_ok ]] && echo " - Problemi con /dev/kvm"
        [[ ! $hugepages_ok ]] && echo " - Problemi con hugepages"
        [[ ! $workspace_ok ]] && echo " - Problemi con il workspace"
        [[ ! $cpu_virt_ok ]] && echo " - Virtualizzazione CPU disabilitata"
        echo "================================================================"
        
        if $fix_applied; then
            echo "Alcune correzioni sono state applicate. Verifica nuovamente..."
            # Richiama ricorsivamente per verificare le correzioni
            check_environment
            return
        fi
        
        echo "Risolvi i problemi sopra indicati prima di riprovare"
        die
    fi
    
    log_success "Verifica ambiente e permessi completata"
}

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

# Calcola uptime della VM in ore:minuti:secondi
get_qemu_uptime() {
    # Calcola e restituisce uptime del processo QEMU in formato HH:MM:SS
    local start_time=$($SUDO_CMD stat -c %Y "/proc/$qemu_pid")
    local now=$(date +%s)
    local elapsed=$((now - start_time))
    local h=$((elapsed / 3600))
    local m=$(((elapsed % 3600) / 60))
    local s=$((elapsed % 60))
    printf "%02d:%02d:%02d" $h $m $s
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
     
    log_debug ""
    log_debug "Dispositivi collegati $(get_device_count) : "
    for dtype in "${VM_DEVICE_TYPES_SUPPORTED[@]}"; do
        local count
        count=$(get_device_count_by_type "$dtype")
        log_debug "  $dtype: $count"
    done
    
    log_debug "Utilizzo : "
    log_debug "Per monitor:"
    log_debug "  $SUDO_CMD nc -U ${QEMU_MONITOR_SOCKET_PATHFILE}"
    log_debug "  $SUDO_CMD socat - UNIX-CONNECT:${QEMU_MONITOR_SOCKET_PATHFILE}"
    log_debug "Per qmp:"
    log_debug "  $SUDO_CMD nc -U ${QEMU_QMP_SOCKET_PATHFILE}"
    log_debug "  $SUDO_CMD socat - UNIX-CONNECT:${QEMU_QMP_SOCKET_PATHFILE}"
    log_debug "Per spice: remote-viewer spice://127.0.0.1:$SPICE_PORT"
    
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

log_array_vm() {
    local -n assoc_array="$1"
    local sep="$VM_CONFIG_CHAR_SEPARATOR"
    local last_prefix=""
    
    for key in $(printf '%s\n' "${!assoc_array[@]}" | sort); do
        current_prefix="${key%%${sep}*}"
        if [[ "$current_prefix" != "$last_prefix" ]]; then
            log_trace ""
            last_prefix="$current_prefix"
        fi
        log_trace "  $key = ${assoc_array[$key]}"
    done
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