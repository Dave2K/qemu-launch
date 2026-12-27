# File: modules/virtiofs.sh
# Descrizione: Gestione filesystem condiviso via virtiofsd.
# Dipendenze: logging.sh, fallback_config.sh, process_manager.sh (per VIRTIOFS_* e process_is_zombie)
# Espone: start_virtiofsd(), cleanup_virtiofsd(), build_qemu_share_args()
# Variabili globali usate: VIRTIOFSD_SOCKET_PATHFILE, VIRTIOFS_HOST_PATH

cleanup_virtiofsd() {
    # La pulizia controlla sempre eventuali residui, anche se la funzione è
    # disabilitata nella configurazione corrente della VM.
    log_operation "Pulizia virtiofsd ..."

    local pid_file="${VIRTIOFSD_SOCKET_PATHFILE}.pid"
    local virtiofsd_pid="" virtiofsd_exe="" virtiofsd_cmdline=""

    if [[ -f "$pid_file" ]]; then
        virtiofsd_pid="$(cat "$pid_file")" || virtiofsd_pid=""
        if [[ ! "$virtiofsd_pid" =~ ^[0-9]+$ ]]; then
            log_error "PID file virtiofsd non valido; lascio invariati PID e socket."
            return 1
        fi

        if process_is_zombie "$virtiofsd_pid"; then
            log_info "virtiofsd già terminato (processo zombie); rimuovo PID e socket residui."
        elif kill -0 "$virtiofsd_pid" 2>/dev/null; then
            virtiofsd_exe="$(readlink -f "/proc/$virtiofsd_pid/exe" 2>/dev/null)" || {
                log_error "Identità di virtiofsd non verificabile; conservo PID e socket."
                return 1
            }
            virtiofsd_cmdline="$(set -o pipefail; cat "/proc/$virtiofsd_pid/cmdline" 2>/dev/null | tr '\0' ' ')" || {
                log_error "Command line di virtiofsd non leggibile; conservo PID e socket."
                return 1
            }
            if [[ -z "$virtiofsd_exe" || -z "$virtiofsd_cmdline" ]]; then
                log_error "Identità di virtiofsd incompleta; conservo PID e socket."
                return 1
            fi
            if [[ "${virtiofsd_exe##*/}" != *virtiofsd* || "$virtiofsd_cmdline" != *"$VIRTIOFSD_SOCKET_PATHFILE"* ]]; then
                log_error "Il PID $virtiofsd_pid non corrisponde al virtiofsd atteso; terminazione rifiutata."
                return 1
            fi
            log_debug "Invio SIGTERM a virtiofsd (PID: $virtiofsd_pid)"
            kill -TERM "$virtiofsd_pid" 2>/dev/null || return 1
            for ((attempt=1; attempt<=AUXILIARY_PROCESS_TIMEOUT*10; attempt++)); do
                process_is_zombie "$virtiofsd_pid" && break
                kill -0 "$virtiofsd_pid" 2>/dev/null || break
                sleep 0.1
            done
            if ! process_is_zombie "$virtiofsd_pid" && kill -0 "$virtiofsd_pid" 2>/dev/null; then
                log_error "virtiofsd è ancora attivo dopo ${AUXILIARY_PROCESS_TIMEOUT} secondi; conservo PID e socket."
                return 1
            fi
        else
            if [[ -d "/proc/$virtiofsd_pid" ]]; then
                log_error "PID virtiofsd esistente ma non verificabile: conservo PID e socket."
                return 1
            fi
        fi
    else
        if [[ -S "$VIRTIOFSD_SOCKET_PATHFILE" ]]; then
            local unix_socket_table
            unix_socket_table="$(cat /proc/net/unix 2>/dev/null)" || {
                log_error "Impossibile verificare i socket Unix: conservo il socket virtiofsd."
                return 1
            }
            if awk -v path="$VIRTIOFSD_SOCKET_PATHFILE" '$NF == path { found=1 } END { exit !found }' <<< "$unix_socket_table"; then
                log_error "Socket virtiofsd ancora attivo senza PID file: non lo rimuovo."
                return 1
            fi
        fi
    fi

    rm -f "$pid_file" || return 1
    rm -f "$VIRTIOFSD_SOCKET_PATHFILE" || return 1
    log_success "Pulizia virtiofsd completata"
}

setup_virtiofsd() {
    [ "$VIRTIOFS_ENABLED" != "true" ] && return

    log_debug "Controllo/Pulizia virtiofsd precedente ..."
    cleanup_virtiofsd || {
        log_error "Pulizia del precedente virtiofsd non riuscita; avvio annullato."
        die
    }

    log_debug "Avvio virtiofsd in corso ..."

    sudo mkdir -p "$VIRTIOFS_HOST_PATH" || {
        log_error "Impossibile creare la directory condivisa: $VIRTIOFS_HOST_PATH"
        die
    }
    # Corregge solo la directory condivisa: mai modificare ricorsivamente i file interni.
    sudo chown "$(whoami):$(id -gn)" "$VIRTIOFS_HOST_PATH" || {
        log_error "Impossibile assegnare la proprietà della directory condivisa."
        die
    }
    sudo chmod 770 "$VIRTIOFS_HOST_PATH" || {
        log_error "Impossibile impostare i permessi della directory condivisa."
        die
    }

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

    "$VIRTIOFSD_BIN_PATHFILE" "${virtiofsd_args[@]}" > /dev/null 2>&1 &
    VIRTIOFSD_PID=$!
    local virtiofsd_pid_file="${VIRTIOFSD_SOCKET_PATHFILE}.pid"
    printf '%s\n' "$VIRTIOFSD_PID" > "$virtiofsd_pid_file" || {
        log_error "Impossibile creare il PID file virtiofsd: $virtiofsd_pid_file"
        kill "$VIRTIOFSD_PID" 2>/dev/null || true
        die
    }

    # Verifica che il processo sia partito
    if ! kill -0 "$VIRTIOFSD_PID" 2>/dev/null; then
        log_error "virtiofsd non è stato avviato correttamente (PID non valido)"
        log_error "controlla anche :  sudo apt update && sudo apt install -y qemu-guest-agent"
        die 
    fi

    for ((i=1; i<=AUXILIARY_PROCESS_TIMEOUT*10; i++)); do
        sleep 0.10
        if [ -S "$VIRTIOFSD_SOCKET_PATHFILE" ]; then
            sudo chown "$USER:kvm" "$VIRTIOFSD_SOCKET_PATHFILE" || {
                log_error "Impossibile assegnare il socket virtiofsd al gruppo kvm"
                die
            }
            sudo chmod 0660 "$VIRTIOFSD_SOCKET_PATHFILE" || {
                log_error "Impossibile limitare i permessi del socket virtiofsd"
                die
            }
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
