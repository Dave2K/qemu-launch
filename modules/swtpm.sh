# File: modules/tpm.sh
# Descrizione: Gestione TPM via swtpm per QEMU.
# Dipendenze: logging.sh, fallback_config.sh, process_manager.sh (per process_is_zombie)

setup_swtpm() {
    [ "$SWTPM_ENABLED" != "true" ] && return 0
    
    log_operation "Configurazione TPM ... "

    # Verifica e installa dipendenze (mantenuto uguale)
    check_tpm_deps() {
        if ! command -v swtpm &>/dev/null || [ ! -f "/usr/lib/x86_64-linux-gnu/libtpms.so.0" ]; then
            log_info "INSTALLAZIONE DIPENDENZE TPM:"
            log_info "sudo apt update && sudo apt install -y swtpm swtpm-tools libtpms-dev libtpms0 "
            die
        fi
    }
    check_tpm_deps
    
    # Avvio swtpm con gestione PID
    log_debug "Avvio swtpm... "
    mkdir -p "$SWTPM_STATE_PATH" || {
        log_error "Impossibile creare la directory di stato TPM: $SWTPM_STATE_PATH"
        return 1
    }
    chmod 700 "$SWTPM_STATE_PATH" || {
        log_error "Impossibile impostare i permessi della directory di stato TPM."
        return 1
    }
    local swtpm_log_target="$SWTPM_LOG_PATHFILE"
    if [[ "${SWTPM_LOG_ENABLED:-true}" != "true" ]]; then
        # Mantiene il logging interno di swtpm disattivato senza creare file.
        swtpm_log_target="/dev/null"
    fi

    swtpm socket --tpmstate dir="$SWTPM_STATE_PATH" \
      --ctrl type=unixio,path="$SWTPM_SOCKET_PATHFILE" \
      --log file="$swtpm_log_target",level=20,truncate \
      --tpm2 \
      --daemon \
      --pid file="$SWTPM_PID_PATHFILE" || {
        log_error "Avvio di swtpm fallito."
        return 1
    }
    #   2>$SWTPM_LOG_PATHFILE &

    # Attesa socket con timeout
    for ((i=1; i<=AUXILIARY_PROCESS_TIMEOUT*5; i++)); do
        sleep 0.2
        if [ -S "$SWTPM_SOCKET_PATHFILE" ]; then
            log_debug "OK (Dopo ${i} tentativi)"
            # chmod 600 "$SWTPM_SOCKET_PATHFILE" || die "Impossibile impostare permessi socket"
            chmod 600 "$SWTPM_SOCKET_PATHFILE" || { log_error "Impossibile impostare permessi socket"; die; }

            break
        elif (( i == AUXILIARY_PROCESS_TIMEOUT*5 )); then
            log_error "Timeout! Socket non creato"
            log_error "Ultimi 10 righe del log:"
            if [ -f "$SWTPM_LOG_PATHFILE" ]; then
                ${SUDO_CMD} tail -n 10 "$SWTPM_LOG_PATHFILE"
            else
                log_warn "Log TPM non disponibile: $SWTPM_LOG_PATHFILE"
            fi
            log_error "Errore critico durante l'avvio di swtpm"
            die 
        fi
    done

    log_success "Configurazione TPM completata"
}

cleanup_swtpm() {
    # La pulizia controlla sempre eventuali residui, anche se TPM è disabilitato
    # nella configurazione corrente della VM.
    log_operation "Pulizia TPM ..."

    local swtpm_pid="" swtpm_exe="" swtpm_cmdline="" process_stopped=true
    if ${SUDO_CMD} test -f "$SWTPM_PID_PATHFILE"; then
        swtpm_pid="$(${SUDO_CMD} cat "$SWTPM_PID_PATHFILE" 2>/dev/null)" || swtpm_pid=""

        if [[ ! "$swtpm_pid" =~ ^[0-9]+$ ]]; then
            log_error "PID file swtpm non valido; lascio invariati PID e socket."
            return 1
        fi

        if process_is_zombie "$swtpm_pid"; then
            log_info "swtpm già terminato (processo zombie); rimuovo PID e socket residui."
        elif ${SUDO_CMD} kill -0 "$swtpm_pid" 2>/dev/null; then
            swtpm_exe="$(${SUDO_CMD} readlink -f "/proc/$swtpm_pid/exe" 2>/dev/null)" || {
                log_error "Identità di swtpm non verificabile: conservo PID e socket."
                return 1
            }
            swtpm_cmdline="$(set -o pipefail; ${SUDO_CMD} cat "/proc/$swtpm_pid/cmdline" 2>/dev/null | tr '\0' ' ')" || {
                log_error "Command line di swtpm non leggibile: conservo PID e socket."
                return 1
            }
            if [[ -z "$swtpm_exe" || -z "$swtpm_cmdline" ]]; then
                log_error "Identità di swtpm incompleta: conservo PID e socket."
                return 1
            fi
            if [[ "${swtpm_exe##*/}" != "swtpm" || "$swtpm_cmdline" != *"$SWTPM_SOCKET_PATHFILE"* ]]; then
                log_error "Il PID $swtpm_pid non identifica l’istanza swtpm attesa ($swtpm_exe); terminazione rifiutata."
                return 1
            fi

            log_debug "Invio SIGTERM a swtpm (PID: $swtpm_pid)"
            ${SUDO_CMD} kill -TERM "$swtpm_pid" 2>/dev/null || {
                log_error "Impossibile terminare swtpm (PID: $swtpm_pid)."
                return 1
            }

            for ((attempt=1; attempt<=AUXILIARY_PROCESS_TIMEOUT*10; attempt++)); do
                process_is_zombie "$swtpm_pid" && break
                ${SUDO_CMD} kill -0 "$swtpm_pid" 2>/dev/null || break
                sleep 0.1
            done
            if ! process_is_zombie "$swtpm_pid" && ${SUDO_CMD} kill -0 "$swtpm_pid" 2>/dev/null; then
                log_error "swtpm è ancora attivo dopo ${AUXILIARY_PROCESS_TIMEOUT} secondi; conservo PID e socket."
                process_stopped=false
            fi
        else
            if [[ -d "/proc/$swtpm_pid" ]]; then
                log_error "PID swtpm esistente ma non verificabile: conservo PID e socket."
                return 1
            fi
        fi
    else
        log_debug "File PID non trovato: $SWTPM_PID_PATHFILE"
        if ${SUDO_CMD} test -S "$SWTPM_SOCKET_PATHFILE"; then
            local unix_socket_table
            unix_socket_table="$(${SUDO_CMD} cat /proc/net/unix 2>/dev/null)" || {
                log_error "Impossibile verificare i socket Unix: conservo il socket swtpm."
                return 1
            }
            if awk -v path="$SWTPM_SOCKET_PATHFILE" '$NF == path { found=1 } END { exit !found }' <<< "$unix_socket_table"; then
                log_error "Socket swtpm ancora attivo senza PID file: non lo rimuovo."
                return 1
            fi
        fi
    fi

    if [[ "$process_stopped" != true ]]; then
        return 1
    fi

    ${SUDO_CMD} rm -f "$SWTPM_PID_PATHFILE" || return 1
    ${SUDO_CMD} rm -f "$SWTPM_SOCKET_PATHFILE" || return 1
    log_success "Pulizia TPM completata"
}

build_qemu_swtpm_args() {
    [ "$SWTPM_ENABLED" != "true" ] && return
    
    local -n args_ref=$1
    args_ref=()
    
    args_ref+=(
        "-chardev" "socket,id=chrtpm,path=$SWTPM_SOCKET_PATHFILE"
        "-tpmdev" "emulator,id=tpm0,chardev=chrtpm"
        "-device" "tpm-tis,tpmdev=tpm0"
    )
}