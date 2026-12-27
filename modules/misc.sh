#!/bin/bash
# File: modules/misc.sh

# Verifica ambiente di lavoro con opzione interattiva.
# Le correzioni vengono verificate; l'aggiunta al gruppo kvm richiede un nuovo login.
check_environment() {
    log_operation "Verifica ambiente e permessi ..."

    local kvm_device="${KVM_DEVICE_PATH:-/dev/kvm}"
    local hugepages_path="${HUGEPAGES_PATH:-/dev/hugepages}"
    local cpuinfo_path="${CPUINFO_PATH:-/proc/cpuinfo}"
    local current_user user_groups answer
    local issues_found=false

    current_user="$(id -un)" || {
        log_error "Impossibile determinare l'utente corrente."
        return 1
    }
    user_groups="$(id -nG "$current_user")" || {
        log_error "Impossibile verificare i gruppi dell'utente."
        return 1
    }

    # 1. Gruppo KVM: usermod non aggiorna i gruppi del processo corrente.
    if [[ " $user_groups " != *" kvm "* ]]; then
        echo
        echo "ATTENZIONE: l'utente $current_user non appartiene al gruppo kvm."
        read -r -n1 -p "Aggiungere automaticamente l'utente al gruppo kvm? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            if sudo usermod -aG kvm "$current_user"; then
                log_warn "Utente aggiunto al gruppo kvm. Eseguire un nuovo login e rilanciare."
            else
                log_error "Impossibile aggiungere l'utente al gruppo kvm."
            fi
        fi
        return 1
    fi

    # 2. Dispositivo KVM.
    if [[ ! -e "$kvm_device" ]]; then
        log_error "Dispositivo KVM non trovato: $kvm_device"
        issues_found=true
    elif [[ ! -r "$kvm_device" || ! -w "$kvm_device" ]]; then
        read -r -n1 -p "Correggere proprietario e permessi di $kvm_device? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            if ! sudo chown root:kvm "$kvm_device" ||
               ! sudo chmod 0660 "$kvm_device"; then
                log_error "Correzione dei permessi KVM non riuscita."
                issues_found=true
            fi
        else
            issues_found=true
        fi
        if [[ ! -r "$kvm_device" || ! -w "$kvm_device" ]]; then
            log_error "Permessi di lettura/scrittura ancora insufficienti su $kvm_device."
            issues_found=true
        fi
    fi

    # 3. HugePages: crea e imposta i permessi, poi verifica il risultato.
    if [[ "${HUGEPAGES_ENABLED:-false}" == "true" ]] &&
       { [[ ! -d "$hugepages_path" ]] || [[ ! -w "$hugepages_path" ]]; }; then
        read -r -n1 -p "Creare/correggere directory e permessi di $hugepages_path? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            if ! sudo mkdir -p "$hugepages_path" ||
               ! sudo chown root:kvm "$hugepages_path" ||
               ! sudo chmod 0770 "$hugepages_path"; then
                log_error "Correzione della directory HugePages non riuscita."
                issues_found=true
            fi
        else
            issues_found=true
        fi
        if [[ ! -d "$hugepages_path" || ! -w "$hugepages_path" ]]; then
            log_error "Directory HugePages assente o non scrivibile: $hugepages_path"
            issues_found=true
        fi
    fi

    # 4. Supporto virtualizzazione CPU.
    if [[ ! -r "$cpuinfo_path" ]] || ! grep -Eq 'svm|vmx' "$cpuinfo_path"; then
        log_error "Virtualizzazione CPU non disponibile o non rilevabile."
        issues_found=true
    fi

    if [[ "$issues_found" == "true" ]]; then
        log_error "Verifica ambiente fallita."
        return 1
    fi

    log_success "Verifica ambiente e permessi completata"
    return 0
}

# Riparazione automatica permessi, con propagazione e verifica degli errori.
fix_environment_perms() {
    log_operation "Riparazione automatica permessi ambiente ..."

    local kvm_device="${KVM_DEVICE_PATH:-/dev/kvm}"
    local hugepages_path="${HUGEPAGES_PATH:-/dev/hugepages}"
    local status=0

    if [[ ! -e "$kvm_device" ]]; then
        log_error "Dispositivo KVM non trovato: $kvm_device"
        status=1
    else
        sudo chown root:kvm "$kvm_device" 2>/dev/null || status=1
        sudo chmod 0660 "$kvm_device" 2>/dev/null || status=1
        [[ -r "$kvm_device" && -w "$kvm_device" ]] || status=1
    fi

    if [[ "${HUGEPAGES_ENABLED:-false}" == "true" ]]; then
        sudo mkdir -p "$hugepages_path" 2>/dev/null || status=1
        if [[ -d "$hugepages_path" ]]; then
            sudo chown root:kvm "$hugepages_path" 2>/dev/null || status=1
            sudo chmod 0770 "$hugepages_path" 2>/dev/null || status=1
        else
            status=1
        fi
        [[ -w "$hugepages_path" ]] || status=1
    fi

    if (( status == 0 )); then
        log_success "Riparazione automatica completata"
    else
        log_error "Riparazione automatica incompleta."
    fi
    return "$status"
}

# RIPARAZIONE PERMESSI USB
fix_permissions() {
    log_operation "Verifica permessi dispositivi ..."

    local status=0
    local index
    local kvm_device="${KVM_DEVICE_PATH:-/dev/kvm}"
    local device_count
    if ! device_count=$(get_device_count) || [[ ! "$device_count" =~ ^[0-9]+$ ]]; then
        log_error "Impossibile determinare il numero di dispositivi configurati."
        return 1
    fi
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
                            if sudo chown root:kvm "$dev_path" &&
                               sudo chmod 660 "$dev_path"; then
                                current_perm="$(stat -c "%a" "$dev_path" 2>/dev/null)" || current_perm=""
                                current_owner="$(stat -c "%U:%G" "$dev_path" 2>/dev/null)" || current_owner=""
                                if [[ "$current_perm" == "660" && "$current_owner" == "root:kvm" ]]; then
                                    echo "✅ Permessi corretti per $dev_path"
                                else
                                    log_error "Verifica permessi USB fallita: $dev_path"
                                    status=1
                                fi
                            else
                                log_error "Correzione permessi USB fallita: $dev_path"
                                status=1
                            fi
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
                        if sudo chown root:$target_group "$real_path" &&
                           sudo chmod 660 "$real_path"; then
                            current_perm="$(stat -c "%a" "$real_path" 2>/dev/null)" || current_perm=""
                            current_owner="$(stat -c "%U:%G" "$real_path" 2>/dev/null)" || current_owner=""
                            if [[ "$current_perm" == "660" && "$current_owner" == "root:$target_group" ]]; then
                                echo "✅ Permessi corretti per $real_path"
                            else
                                log_error "Verifica permessi dispositivo fallita: $real_path"
                                status=1
                            fi
                        else
                            log_error "Correzione permessi dispositivo fallita: $real_path"
                            status=1
                        fi
                    else
                        log_warn "Permessi dispositivo non corretti - problemi possibili"
                    fi
                fi
            else
                log_warn "Percorso non valido o non un dispositivo a blocchi: $device_file"
            fi
        fi
    done
    
    # 3. Verifica aggiuntiva del dispositivo KVM.
    if [[ ! -r "$kvm_device" || ! -w "$kvm_device" ]]; then
        echo
        echo "===================================================================="
        echo "⚠️  Permessi insufficienti su $kvm_device"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chown root:kvm $kvm_device"
        echo "  sudo chmod 0660 $kvm_device"
        echo "===================================================================="
        echo

        read -r -n1 -p "Vuoi correggere automaticamente? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            if sudo chown root:kvm "$kvm_device" &&
               sudo chmod 0660 "$kvm_device"; then
                if [[ -r "$kvm_device" && -w "$kvm_device" ]]; then
                    echo "✅ Permessi $kvm_device corretti!"
                else
                    log_error "Verifica permessi KVM fallita: $kvm_device"
                    status=1
                fi
            else
                log_error "Correzione permessi KVM fallita: $kvm_device"
                status=1
            fi
        else
            log_warn "Permessi $kvm_device insufficienti - problemi possibili"
        fi
    fi

    if (( status != 0 )); then
        log_error "Verifica permessi dispositivi completata con errori."
        return 1
    fi

    log_success "Verifica permessi dispositivi completata"
    return 0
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
    local qemu_pid="" qemu_still_running=false cleanup_deferred=false match_status=0 cleanup_status=0
    local shutdown_timeout="${QEMU_SHUTDOWN_TIMEOUT:-${AUXILIARY_PROCESS_TIMEOUT:-5}}"

    if [[ ! "$shutdown_timeout" =~ ^[0-9]+$ ]]; then
        log_warn "QEMU_SHUTDOWN_TIMEOUT non valido: uso 5 secondi."
        shutdown_timeout=5
    fi

    if [[ -z "${QEMU_PID_PATHFILE:-}" || ! -e "$QEMU_PID_PATHFILE" ]]; then
        if [[ "${SCRIPT_PRE_QEMU_CLEANUP:-false}" == true ]]; then
            log_info "QEMU non avviato o già terminato: rilascio le risorse preparate dal launcher."
        else
            log_warn "PID file QEMU assente o non accessibile: conservo le risorse runtime."
            qemu_still_running=true
            cleanup_deferred=true
        fi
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
        log_warn "Pulizia HugePages, socket QEMU, virtiofsd e TPM rinviata: QEMU potrebbe essere ancora attivo o non identificabile."
    else
        cleanup_hugepages || { log_warn "Pulizia HugePages non completata."; cleanup_status=1; }
        cleanup_virtiofsd || { log_warn "Pulizia virtiofsd non completata."; cleanup_status=1; }
        cleanup_swtpm || { log_warn "Pulizia TPM non completata."; cleanup_status=1; }

        # QEMU non è attivo: rimuove i socket IPC della VM, che QEMU
        # può lasciare sul filesystem dopo arresti anomali o shutdown.
        local socket_path
        for socket_path in "${QEMU_QMP_SOCKET_PATHFILE:-}" "${QEMU_MONITOR_SOCKET_PATHFILE:-}" "${SPICE_SOCKET_PATHFILE:-}"; do
            [[ -n "$socket_path" ]] || continue
            if [[ -e "$socket_path" || -S "$socket_path" ]]; then
                if ! "${privilege[@]}" rm -f -- "$socket_path"; then
                    log_warn "Impossibile rimuovere il socket QEMU: $socket_path"
                    cleanup_status=1
                else
                    log_debug "Socket QEMU rimosso: $socket_path"
                fi
            fi
        done
        if [[ -n "${SPICE_SOCKET_PATHFILE:-}" ]]; then
            rmdir -- "$(dirname -- "$SPICE_SOCKET_PATHFILE")" 2>/dev/null || true
        fi
    fi

    if [[ "$qemu_still_running" == true ]]; then
        log_warn "Pulizia finale rinviata: risorse runtime conservate."
        # L’assenza del PID file, fuori dalla fase pre-QEMU, è una condizione
        # conservativa: non si toccano risorse potenzialmente in uso, ma non
        # si trasforma il rinvio della pulizia in un errore dello shutdown.
        [[ "$cleanup_deferred" == true ]] || cleanup_status=1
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