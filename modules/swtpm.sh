# File: modules/tpm.sh
# Descrizione: Gestione TPM via swtpm per QEMU.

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
    mkdir -p "$SWTPM_STATE_PATH"
    chmod 700 "$SWTPM_STATE_PATH"
    swtpm socket --tpmstate dir="$SWTPM_STATE_PATH" \
      --ctrl type=unixio,path="$SWTPM_SOCKET_PATHFILE" \
      --log file="$SWTPM_LOG_PATHFILE",level=20,truncate \
      --tpm2 \
      --daemon \
      --pid file="$SWTPM_PID_PATHFILE" 
    #   2>$SWTPM_LOG_PATHFILE &

    # Attesa socket con timeout
    for i in {1..15}; do
        sleep 0.2
        if [ -S "$SWTPM_SOCKET_PATHFILE" ]; then
            log_debug "OK (Dopo ${i} tentativi)"
            # chmod 600 "$SWTPM_SOCKET_PATHFILE" || die "Impossibile impostare permessi socket"
            chmod 600 "$SWTPM_SOCKET_PATHFILE" || { log_error "Impossibile impostare permessi socket"; die; }

            break
        elif [ $i -eq 15 ]; then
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
    [ "$SWTPM_ENABLED" != "true" ] && return
    
    log_operation "Pulizia TPM ..."
    
    if ${SUDO_CMD} test -e "$SWTPM_PID_PATHFILE"; then
        log_debug "Terminazione processo: $(${SUDO_CMD} cat "$SWTPM_PID_PATHFILE")"
        ${SUDO_CMD} kill -TERM "$(${SUDO_CMD} cat "$SWTPM_PID_PATHFILE")" 2>/dev/null || true
        log_debug "Rimozione file PID: $SWTPM_PID_PATHFILE ... "
        ${SUDO_CMD} rm "$SWTPM_PID_PATHFILE"
    else
        log_debug "File PID non trovato: $SWTPM_PID_PATHFILE"
    fi    
    if ${SUDO_CMD} test -e "$SWTPM_SOCKET_PATHFILE"; then
        log_debug "Rimozione file SOCKET: $SWTPM_SOCKET_PATHFILE ... "
        ${SUDO_CMD} rm "$SWTPM_SOCKET_PATHFILE" 2>/dev/null
    else
        log_debug "File SOCKET non trovato: $SWTPM_SOCKET_PATHFILE"
    fi 
       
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