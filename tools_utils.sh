#!/bin/bash
# File: tools_utils.sh
# Funzioni di utilità per gestione QEMU

# Rileva PID QEMU e verifica che il processo sia attivo
check_qemu_pid() {
    local pid_file="${QEMU_PID_PATHFILE:-}"
    if [[ -z "$pid_file" ]] || ! ${SUDO_CMD} test -f "$pid_file"; then
        echo "Errore: file PID non trovato ($pid_file)" >&2
        return 1
    fi

    local pid
    pid="$(${SUDO_CMD} cat "$pid_file" 2>/dev/null)" || {
        echo "Errore: impossibile leggere il file PID ($pid_file)" >&2
        return 1
    }
    if [[ ! "$pid" =~ ^[0-9]+$ ]]; then
        echo "Errore: PID non valido nel file $pid_file" >&2
        return 1
    fi

    if qemu_process_matches_vm "$pid"; then
        qemu_pid="$pid"
        return 0
    else
        local status=$?
        if [[ "$status" -eq 2 ]]; then
            echo "Errore: impossibile verificare l'identità del processo PID $pid" >&2
        else
            echo "Errore: il PID $pid non appartiene alla VM '$VM_NAME' configurata." >&2
        fi
        return 1
    fi
}

# Verifica i permessi USB all'avvio
verify_usb_permissions() {
    # 1. Verifica che l'utente sia nel gruppo kvm
    if ! groups | grep -q '\bkvm\b'; then
        echo
        echo "===================================================================="
        echo "❌ ERRORE: L'utente $(whoami) non è nel gruppo kvm"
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
        return 1
    fi
    
    # 2. Verifica permessi socket monitor
    local socket="$QEMU_MONITOR_SOCKET_PATHFILE"
    if [ ! -S "$socket" ]; then
        echo
        echo "===================================================================="
        echo "❌ ERRORE: Socket monitor non trovato: $socket"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  1. Verifica che QEMU sia in esecuzione"
        echo "  2. Controlla il percorso del socket nella configurazione"
        echo "===================================================================="
        echo
        return 1
    fi
    
    local perms=$(stat -c "%A" "$socket")
    local owner=$(stat -c "%U" "$socket")
    local group=$(stat -c "%G" "$socket")
    
    # 3. Verifica permessi sul socket
    if [[ ! "$perms" =~ "rw" ]]; then
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Permessi insufficienti sul socket: $perms"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chmod 660 $socket"
        echo "  sudo chown $USER:kvm $socket"
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi correggere automaticamente i permessi? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown $USER:kvm "$socket"
            sudo chmod 660 "$socket"
            echo "✅ Permessi corretti!"
            return 0
        else
            return 1
        fi
    fi
    
    # 4. Verifica gruppo del socket
    if [[ "$group" != "kvm" ]]; then
        echo
        echo "===================================================================="
        echo "⚠️  ATTENZIONE: Gruppo errato per il socket: $group (dovrebbe essere kvm)"
        echo "--------------------------------------------------------------------"
        echo "Per risolvere:"
        echo "  sudo chown :kvm $socket"
        echo "===================================================================="
        echo
        
        read -n1 -p "Vuoi correggere automaticamente i permessi? (s/n): " answer
        echo
        if [[ "$answer" == "s" ]]; then
            sudo chown :kvm "$socket"
            echo "✅ Gruppo corretto!"
            return 0
        else
            return 1
        fi
    fi
    
    echo "✅ Tutti i controlli permessi USB superati"
    return 0
}

# Esegue comando sul monitor QEMU e ritorna output o errore
qemu_monitor_cmd() {
    # Esegue un comando sul monitor QEMU tramite socat
    local cmd="$1"
    local res
    
    # Solo per operazioni USB verifichiamo i permessi specifici
    if [[ "$cmd" == *"usb-host"* ]]; then
        if ! verify_usb_permissions; then
            echo "Impossibile comunicare con il monitor QEMU: problemi di permessi."
            return 1
        fi
    fi

    res=$(echo "$cmd" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
    local status=$?

    if [[ $status -ne 0 ]]; then
        echo "Errore di comunicazione con QEMU: $res"
        return $status
    elif echo "$res" | grep -iq '^Error:'; then
        echo "Errore QEMU monitor: $res"
        return 1
    else
        echo "$res"
        return 0
    fi
}

# Stampa tutti i parametri di avvio QEMU, riga per riga e ben formattati
print_qemu_parameters() {
    # Legge e stampa i parametri di avvio QEMU dal cmdline del processo
    local prev_opt=""
    local line=""
    
    while IFS= read -r arg; do
        if [[ "$arg" == -* ]]; then
            if [[ -n "$line" ]]; then
                echo "  $line"
            fi
            line="$arg"
            prev_opt="$arg"
        else
            line+=" $arg"
        fi
    done < <(tr '\0' '\n' < "/proc/$qemu_pid/cmdline")

    if [[ -n "$line" ]]; then
        echo "  $line"
    fi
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

# Estrae info CPU dalla riga 'info cpus' del monitor QEMU
get_qemu_cpu_info() {
    # Ottiene e stampa informazioni CPU dalla VM tramite comando monitor
    qemu_monitor_cmd "info cpus" | sed 's/^/  /'
}

# Estrae info memoria dalla riga 'info balloon' o 'info mem' (fallback)
get_qemu_memory_info() {
    # Ottiene e stampa informazioni memoria (balloon o altro) da QEMU
    local balloon=$({ qemu_monitor_cmd "info balloon" || echo ""; } 2>/dev/null)
    if [[ -n "$balloon" ]]; then
        echo "  Balloon memory info:"
        echo "$balloon" | sed 's/^/    /'
    else
        echo "  No balloon info available"
    fi
}

# Estrae info storage dai dispositivi block
get_qemu_storage_info() {
    # Ottiene info dispositivi block da comando 'info block'
    local blockinfo=$(qemu_monitor_cmd "info block" 2>/dev/null)
    if [[ -n "$blockinfo" ]]; then
        echo "$blockinfo" | sed 's/^/  /'
    else
        echo "  No storage devices found"
    fi
}

# Estrae info rete dai dispositivi net
get_qemu_network_info() {
    # Ottiene info dispositivi di rete da comando 'info network'
    local netinfo=$(qemu_monitor_cmd "info network" 2>/dev/null)
    if [[ -n "$netinfo" ]]; then
        echo "$netinfo" | sed 's/^/  /'
    else
        echo "  No network devices found"
    fi
}

# Estrae info audio, video, input (dispositivi usb, video, audio)
get_qemu_av_info() {
    # Ottiene info dispositivi audio/video/input da 'info usb', 'info pci', ecc.
    echo "  USB devices:"
    qemu_monitor_cmd "info usb" 2>/dev/null | sed 's/^/    /'
    echo
    echo "  PCI devices:"
    qemu_monitor_cmd "info pci" 2>/dev/null | sed 's/^/    /'
}

# Estrae info monitor, spice e tpm
get_qemu_monitor_spice_tpm_info() {
    # Ottiene info dispositivi monitor, spice, tpm da 'info chardev'
    local info=$(qemu_monitor_cmd "info chardev" 2>/dev/null)
    if [[ -n "$info" ]]; then
        echo "$info" | sed 's/^/  /'
    else
        echo "  No monitor/SPICE/TPM devices found"
    fi
}

# Visualizza info generali e risorse della VM
print_qemu_info() {
    # Stampa tutte le informazioni rilevanti della VM QEMU in sezioni ordinate
    check_qemu_pid

    echo "========== INFO QEMU =========="
    echo " PID:        $qemu_pid"
    echo " Uptime:     $(get_qemu_uptime)"
    echo " Eseguibile: $($SUDO_CMD readlink -f /proc/$qemu_pid/exe)"
    echo

    echo "------ Risorse principali ------"
    get_qemu_cpu_info
    get_qemu_memory_info
    echo

    echo "------ Storage ------"
    get_qemu_storage_info
    echo

    echo "------ Rete ------"
    get_qemu_network_info
    echo

    echo "------ Audio / Video / Input ------"
    get_qemu_av_info
    echo

    echo "------ Monitor / SPICE / TPM ------"
    get_qemu_monitor_spice_tpm_info
    echo
}

# # CORREZIONE PERMESSI USB CON PADDING 3 CIFRE
# fix_usb_device_permissions() {
#     local bus="$1"
#     local device="$2"
#     # Converti a 3 cifre con padding
#     local bus_padded=$(printf "%03d" "$bus")
#     local device_padded=$(printf "%03d" "$device")
#     local dev_path="/dev/bus/usb/${bus_padded}/${device_padded}"

#     if [[ ! -e "$dev_path" ]]; then
#         echo "Il dispositivo USB non esiste: $dev_path" >&2
#         return 1
#     fi

#     # Correzione avanzata dei permessi
#     sudo chown root:kvm "$dev_path"
#     sudo chmod 660 "$dev_path"
#     sudo udevadm trigger --action=change --subsystem-match=usb "$dev_path"
#     sleep 0.5
    
#     echo "✅ Permessi corretti per $dev_path"
#     return 0
# }

# # Gestisce l'hotplug USB con correzione automatica
# usb_hotplug_with_retry() {
#     local bus="$1"
#     local device="$2"
#     local id="$3"
    
#     local cmd="device_add usb-host,hostbus=$bus,hostaddr=$device,id=$id"
#     local res
#     local status

#     # Primo tentativo
#     res=$(qemu_monitor_cmd "$cmd")
#     status=$?
    
#     # Se fallisce, correggi i permessi e ritenta
#     if [[ $status -ne 0 ]]; then
#         log_warn "Primo tentativo fallito, correggo permessi..."
#         fix_usb_device_permissions "$bus" "$device"
        
#         # Secondo tentativo
#         res=$(qemu_monitor_cmd "$cmd")
#         status=$?
#         if [[ $status -ne 0 ]]; then
#             log_error "Secondo tentativo fallito"
#             return $status
#         fi
#         log_success "Successo al secondo tentativo!"
#         return 0
#     fi
    
#     echo "$res"
#     return $status
# }