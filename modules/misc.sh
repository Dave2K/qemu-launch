#!/bin/bash
# File: modules/misc.sh

# Verifica ambiente di lavoro con opzione interattiva
check_environment() {
    log_operation "Verifica ambiente e permessi ..."
    
    local issues_found=false
    local fix_applied=false
    
    # 1. Verifica gruppo KVM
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
        
        read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo usermod -aG kvm $(whoami)
            echo "✅ Utente aggiunto al gruppo kvm!"
            echo "Per rendere effettivo, esegui: newgrp kvm o riloggati"
            fix_applied=true
        fi
    fi
    
    # 2. Verifica permessi /dev/kvm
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
        
        read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown root:kvm /dev/kvm
            sudo chmod 0660 /dev/kvm
            fix_applied=true
            echo "✅ Permessi /dev/kvm corretti!"
        fi
    fi
    
    # 3. Verifica permessi hugepages (se abilitati)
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
                fix_applied=true
                echo "✅ Directory /dev/hugepages creata!"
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
            
            read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
            echo
            if [[ "$answer" == "s" ]]; then
                sudo chown root:kvm /dev/hugepages
                sudo chmod 0770 /dev/hugepages
                fix_applied=true
                echo "✅ Permessi /dev/hugepages corretti!"
            fi
        fi
    fi
    
    # 4. Verifica supporto virtualizzazione CPU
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
    fi
    
    # 5. Se sono state applicate correzioni, riverifica
    if $fix_applied; then
        echo "Correzioni applicate, verifica nuovamente..."
        check_environment
        return
    fi
    
    # 6. Se ci sono problemi non risolti, termina
    if $issues_found; then
        echo
        echo "================================================================"
        echo "❌ PROBLEMI RILEVATI:"
        [[ ! -r /dev/kvm ]] && echo " - Problemi con /dev/kvm"
        [[ "$HUGEPAGES_ENABLED" == "true" && ! -w /dev/hugepages ]] && echo " - Problemi con hugepages"
        echo "================================================================"
        die
    fi
    
    log_success "Verifica ambiente e permessi completata"
}

# Funzione di riparazione automatica permessi (non interattiva)
fix_environment_perms() {
    log_operation "Riparazione automatica permessi ambiente ..."
    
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
    
    log_success "Riparazione automatica completata"
}

# RIPARAZIONE PERMESSI USB
fix_permissions() {
    log_operation "Verifica permessi dispositivi ..."
    
    local device_count=$(get_device_count)
    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_file=$(get_device_param "$index" "file" true)
        
        # 1. Gestione dispositivi USB
        if [[ "$device_type" == "usb-host" ]]; then
            local bus=$(get_device_param "$index" "hostbus" true)
            local device=$(get_device_param "$index" "hostaddr" true)
            
            if [[ -n "$bus" && -n "$device" ]]; then
                # Converti in formato a 3 cifre
                bus=$(printf "%03d" "$bus")
                device=$(printf "%03d" "$device")
                local dev_path="/dev/bus/usb/$bus/$device"
                
                if [[ -e "$dev_path" ]]; then
                    local current_perm current_owner
                    current_perm="$(stat -c "%a" "$dev_path" 2>/dev/null)" || current_perm=""
                    current_owner="$(stat -c "%U:%G" "$dev_path" 2>/dev/null)" || current_owner=""
                    
                    if [[ "$current_perm" != "660" || "$current_owner" != "root:kvm" ]]; then
                        echo
                        echo "===================================================================="
                        echo "⚠️  Permessi errati per dispositivo USB:"
                        echo "  Path: $dev_path"
                        echo "  Permessi attuali: $current_perm ($current_owner)"
                        echo "  Permessi richiesti: 660 (root:kvm)"
                        echo "--------------------------------------------------------------------"
                        echo "Per risolvere:"
                        echo "  sudo chown root:kvm $dev_path"
                        echo "  sudo chmod 660 $dev_path"
                        echo "===================================================================="
                        echo
                        
                        read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
                        echo
                        if [[ "$answer" == "s" ]]; then
                            sudo chown root:kvm "$dev_path"
                            sudo chmod 660 "$dev_path"
                            echo "✅ Permessi corretti per $dev_path"
                        else
                            log_warn "Permessi USB non corretti - problemi possibili"
                        fi
                    fi
                else
                    log_warn "Dispositivo USB non trovato: $dev_path"
                fi
            fi
        
        # 2. Gestione dispositivi a blocchi (/dev/*)
        elif [[ -n "$device_file" && $device_file == /dev/* ]]; then
            local real_path current_perm current_owner
            real_path="$(realpath "$device_file" 2>/dev/null)" || real_path=""

            if [[ -b "$real_path" ]]; then
                current_perm="$(stat -c "%a" "$real_path" 2>/dev/null)" || current_perm=""
                current_owner="$(stat -c "%U:%G" "$real_path" 2>/dev/null)" || current_owner=""
                
                # Determina il gruppo corretto in base al tipo di dispositivo
                local target_group="disk"
                if [[ "$real_path" =~ /dev/nvme ]]; then
                    target_group="disk"  # NVMe
                elif [[ "$real_path" =~ /dev/sd ]]; then
                    target_group="disk"  # SATA/SCSI
                elif [[ "$real_path" =~ /dev/vd ]]; then
                    target_group="disk"  # VirtIO
                fi
                
                if [[ "$current_perm" != "660" || "$current_owner" != "root:$target_group" ]]; then
                    echo
                    echo "===================================================================="
                    echo "⚠️  Permessi errati per dispositivo a blocchi:"
                    echo "  Dispositivo: $real_path"
                    echo "  Permessi attuali: $current_perm ($current_owner)"
                    echo "  Permessi richiesti: 660 (root:$target_group)"
                    echo "--------------------------------------------------------------------"
                    echo "Per risolvere:"
                    echo "  sudo chown root:$target_group $real_path"
                    echo "  sudo chmod 660 $real_path"
                    echo "===================================================================="
                    echo
                    
                    read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
                    echo
                    if [[ "$answer" == "s" ]]; then
                        sudo chown root:$target_group "$real_path"
                        sudo chmod 660 "$real_path"
                        echo "✅ Permessi corretti per $real_path"
                    else
                        log_warn "Permessi dispositivo non corretti - problemi possibili"
                    fi
                fi
            else
                log_warn "Percorso non valido o non un dispositivo a blocchi: $device_file"
            fi
        fi
    done
    
    # 3. Verifica aggiuntiva per /dev/kvm (sempre necessario)
    if [[ ! -r /dev/kvm ]] || [[ ! -w /dev/kvm ]]; then
        echo
        echo "===================================================================="
        echo "⚠️  Permessi insufficienti su /dev/kvm"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chown root:kvm /dev/kvm"
        echo "  sudo chmod 0660 /dev/kvm"
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown root:kvm /dev/kvm
            sudo chmod 0660 /dev/kvm
            echo "✅ Permessi /dev/kvm corretti!"
        else
            log_warn "Permessi /dev/kvm insufficienti - problemi possibili"
        fi
    fi
    
    log_success "Verifica permessi dispositivi completata"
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

# Pulizia finale: best effort e con verifica del PID prima di terminare QEMU.
cleanup_all() {
    log_operation "Pulizia finale ..."

    local -a privilege=()
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")
    local qemu_pid="" qemu_still_running=false match_status=0 cleanup_status=0
    local shutdown_timeout="${QEMU_SHUTDOWN_TIMEOUT:-${AUXILIARY_PROCESS_TIMEOUT:-5}}"

    if [[ ! "$shutdown_timeout" =~ ^[0-9]+$ ]]; then
        log_warn "QEMU_SHUTDOWN_TIMEOUT non valido: uso 5 secondi."
        shutdown_timeout=5
    fi

    if [[ -z "${QEMU_PID_PATHFILE:-}" || ! -e "$QEMU_PID_PATHFILE" ]]; then
        log_warn "PID file QEMU assente o non accessibile: conservo le risorse runtime."
        qemu_still_running=true
    else
        qemu_pid="$("${privilege[@]}" cat "$QEMU_PID_PATHFILE" 2>/dev/null)" || qemu_pid=""
        if [[ ! "$qemu_pid" =~ ^[0-9]+$ ]]; then
            log_warn "PID file QEMU non leggibile o non valido: conservo PID file e risorse runtime."
            qemu_still_running=true
        else
            if qemu_process_matches_vm "$qemu_pid"; then
                log_debug "Invio SIGTERM alla VM '$VM_NAME' (PID: $qemu_pid)"
                "${privilege[@]}" kill -TERM "$qemu_pid" 2>/dev/null ||
                    log_warn "Invio SIGTERM a QEMU non riuscito (PID: $qemu_pid)."

                for ((attempt=1; attempt<=shutdown_timeout*5; attempt++)); do
                    if qemu_process_matches_vm "$qemu_pid"; then
                        sleep 0.2
                    else
                        match_status=$?
                        break
                    fi
                done

                if qemu_process_matches_vm "$qemu_pid"; then
                    log_warn "QEMU è ancora attivo dopo ${shutdown_timeout} secondi; conservo PID e risorse runtime."
                    qemu_still_running=true
                else
                    match_status=$?
                    if [[ "$match_status" -eq 2 ]]; then
                        log_warn "Identità QEMU non verificabile dopo SIGTERM: conservo PID e risorse runtime."
                        qemu_still_running=true
                    fi
                fi
            else
                match_status=$?
                if [[ "$match_status" -eq 2 ]]; then
                    log_warn "Identità del PID $qemu_pid non verificabile: conservo PID e risorse runtime."
                    qemu_still_running=true
                else
                    log_warn "Il PID $qemu_pid non appartiene alla VM '$VM_NAME' o è terminato: non lo termino."
                fi
            fi
        fi

        if [[ "$qemu_still_running" != true ]]; then
            if ! "${privilege[@]}" rm -f "$QEMU_PID_PATHFILE" 2>/dev/null; then
                log_warn "Impossibile rimuovere il PID file: $QEMU_PID_PATHFILE"
                cleanup_status=1
            fi
        fi
    fi

    if [[ "$qemu_still_running" == true ]]; then
        log_warn "Pulizia HugePages, virtiofsd e TPM rinviata: QEMU potrebbe essere ancora attivo o non identificabile."
    else
        cleanup_hugepages || { log_warn "Pulizia HugePages non completata."; cleanup_status=1; }
        cleanup_virtiofsd || { log_warn "Pulizia virtiofsd non completata."; cleanup_status=1; }
        cleanup_swtpm || { log_warn "Pulizia TPM non completata."; cleanup_status=1; }
    fi

    if [[ "$qemu_still_running" == true ]]; then
        log_warn "Pulizia finale rinviata: risorse runtime conservate."
    elif (( cleanup_status == 0 )); then
        log_success "Pulizia finale completata"
    else
        log_warn "Pulizia finale completata con errori."
    fi
    return "$cleanup_status"
}

# Converte una quantità con suffisso K, M o G in kB.

convert_to_kb() {
    local val="${1:-}"
    local num unit

    if [[ "$val" =~ ^([0-9]+)[[:space:]]*([kKmMgG])$ ]]; then
        num=$((10#${BASH_REMATCH[1]}))
        unit="${BASH_REMATCH[2],,}"
    else
        log_error "convert_to_kb fallita! Valore non valido: '$val'. Unità accettate: K, M, G."
        die
    fi

    case "$unit" in
        k) echo "$num" ;;
        m) echo $((num * 1024)) ;;
        g) echo $((num * 1024 * 1024)) ;;
        *)
            log_error "convert_to_kb fallita! Unità sconosciuta: $unit. Valori accettati: K M G."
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

# Mostra in modo leggibile tutte le info nell'array associativo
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
    log_debug "Oggetti collegati $(get_device_count) : "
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
    # log_debug "Per spice: remote-viewer spice://127.0.0.1:$SPICE_PORT"
    log_debug "Per RDP: xfreerdp /v:vm-windows /u:davide /p:1 /dynamic-resolution"
    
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