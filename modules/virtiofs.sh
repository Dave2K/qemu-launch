# File: modules/virtiofs.sh
# Descrizione: Gestione filesystem condiviso via virtiofsd.
# Dipendenze: logging.sh, fallback_config.sh (per VIRTIOFS_* variabili)
# Espone: start_virtiofsd(), cleanup_virtiofsd(), build_qemu_share_args()
# Variabili globali usate: VIRTIOFSD_SOCKET_PATHFILE, VIRTIOFS_HOST_PATH

cleanup_virtiofsd() {
    [ "$VIRTIOFS_ENABLED" != "true" ] && return

    log_operation "Pulizia virtiofsd ..."

    # Controlla se il processo virtiofsd associato al socket è attivo
    if sudo pgrep -f "virtiofsd.*$VIRTIOFSD_SOCKET_PATHFILE" > /dev/null; then
        # Se esiste, termina il processo
        if sudo pkill -f "virtiofsd.*$VIRTIOFSD_SOCKET_PATHFILE"; then
            log_debug "Processo virtiofsd terminato"
        else
            log_debug "Errore durante la terminazione del processo virtiofsd"
        fi
    else
        log_debug "Nessun processo virtiofsd attivo per il file SOCKET: $VIRTIOFSD_SOCKET_PATHFILE"
    fi

    # Controlla se il file socket esiste prima di rimuoverlo
    if [ -e "$VIRTIOFSD_SOCKET_PATHFILE" ]; then
        if sudo rm -f "$VIRTIOFSD_SOCKET_PATHFILE"; then
            log_debug "File SOCKET rimosso: $VIRTIOFSD_SOCKET_PATHFILE"
        else
            log_error "Errore durante la rimozione del file SOCKET: $VIRTIOFSD_SOCKET_PATHFILE"
        fi
    else
        log_debug "File SOCKET non trovato: $VIRTIOFSD_SOCKET_PATHFILE"
    fi


    # Controlla se il file pid "fantasma" esiste prima di rimuoverlo
    local ghost_pid_file="$VIRTIOFSD_SOCKET_PATHFILE.pid"
    if sudo test -e "$ghost_pid_file"; then
        if sudo rm -f "$ghost_pid_file"; then
            log_debug "File SOCKET FANTASMA rimosso: $ghost_pid_file"
        else
            log_error "Errore durante la rimozione del file SOCKET FANTASMA: $ghost_pid_file"
        fi
    else
        log_debug "File SOCKET FANTASMA non trovato: $ghost_pid_file"
    fi

    log_success "Pulizia virtiofsd completata"
}

setup_virtiofsd() {
    [ "$VIRTIOFS_ENABLED" != "true" ] && return

    log_debug "Controllo/Pulizia virtiofsd precedente ..."
    cleanup_virtiofsd

    log_debug "Avvio virtiofsd in corso ..."

    sudo mkdir -p "$VIRTIOFS_HOST_PATH"
    # Corregge solo la directory condivisa: mai modificare ricorsivamente i file interni.
    sudo chown "$(whoami):$(id -gn)" "$VIRTIOFS_HOST_PATH"
    sudo chmod 770 "$VIRTIOFS_HOST_PATH"

    local virtiofsd_args=(
        --shared-dir="$VIRTIOFS_HOST_PATH"
        --socket-path="$VIRTIOFSD_SOCKET_PATHFILE"
        --cache=auto
        --sandbox=none
        # Workaround temporaneo: registra e non blocca le syscall non previste dal filtro seccomp.
        --seccomp=log
        --allow-direct-io
        --writeback
        --log-level="$VIRTIOFSD_LOG_LEVEL"
        --thread-pool-size="$(nproc)"
    )

    "$VIRTIOFSD_BIN_PATHFILE" "${virtiofsd_args[@]}" > "$VIRTIOFSD_LOG_PATHFILE" 2>&1 &
    VIRTIOFSD_PID=$!

    # Verifica che il processo sia partito
    if ! kill -0 "$VIRTIOFSD_PID" 2>/dev/null; then
        log_error "virtiofsd non è stato avviato correttamente (PID non valido)"
        log_error "controlla anche :  sudo apt update && sudo apt install -y qemu-guest-agent"
        die 
    fi

    for i in {1..10}; do
        sleep 0.10
        if [ -S "$VIRTIOFSD_SOCKET_PATHFILE" ]; then
            sudo chmod a+rwx "$VIRTIOFSD_SOCKET_PATHFILE"
            sudo chown "$USER:" "$VIRTIOFSD_SOCKET_PATHFILE"
            log_debug "Socket creato"
            log_debug "Permessi socket: $(stat -c "%A %U %G" "$VIRTIOFSD_SOCKET_PATHFILE")"
            log_debug "Logging virtiofsd output to: $VIRTIOFSD_LOG_PATHFILE"
            log_success "VirtioFS inizializzato dopo $i tentativi"
            return 0
        fi
    done

    log_error "Timeout nella creazione del socket"
    die 
}

build_qemu_share_args() {
    [ "$VIRTIOFS_ENABLED" != "true" ] && return

    local -n args_ref=$1
    args_ref=()

    args_ref+=(
        -chardev "$VIRTIOFSD_CHARDEV_OPTS"
        -device "$VIRTIOFSD_DEVICE_OPTS"
    )
    if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" != "true" ]]; then
        args_ref+=(
            "-object" "memory-backend-memfd,id=mem,size=${VM_MEMORY_ALLOCATED},share=on"
            "-numa" "node,memdev=mem"
        )
    fi
}
