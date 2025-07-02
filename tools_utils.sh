#!/bin/bash
# File: tools_utils.sh
# Funzioni di utilità per gestione QEMU

# Imposta SUDO_CMD se serve
maybe_sudo() {
    # Imposta la variabile SUDO_CMD se serve per eseguire comandi con sudo
    SUDO_CMD=""
    if [[ "$QEMU_REQUIRE_SUDO" == true ]]; then
        SUDO_CMD="sudo"
    fi

    # Se non siamo nel gruppo kvm, forziamo sudo
    if ! groups | grep -q '\bkvm\b'; then
        SUDO_CMD="sudo"
        echo "⚠️  ATTENZIONE: Utente non nel gruppo kvm - forzato uso sudo"
    fi
}

# Rileva PID QEMU e verifica che il processo sia attivo
check_qemu_pid() {
    # Controlla se il file PID esiste, se il processo è attivo e se è un processo QEMU
    local pid_file="$QEMU_PID_PATHFILE"

    if ! $SUDO_CMD test -f "$pid_file"; then
        echo "Errore: file PID non trovato ($pid_file)"
        exit 1
    fi

    local pid=$($SUDO_CMD cat "$pid_file")
    if ! $SUDO_CMD test -d "/proc/$pid"; then
        echo "Errore: processo QEMU non attivo (PID: $pid)"
        exit 1
    fi

    local exe=$($SUDO_CMD readlink -f "/proc/$pid/exe" 2>/dev/null)
    if [[ "$exe" != *qemu-system-* ]]; then
        echo "Errore: PID $pid non appartiene a QEMU ($exe)"
        exit 1
    fi

    qemu_pid="$pid"
}

# Verifica i permessi per l'hotplug USB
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
        return 1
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
        return 1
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