#!/bin/bash
# File: modules/misc.sh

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

