# File: modules/tpm.sh
# Descrizione: Gestione TPM via swtpm per QEMU.

setup_swtpm() {
    [ "$SWTPM_ENABLED" != "true" ] && return 0
    
    log_operation "Configurazione TPM ... "

    # Verifica e installa dipendenze (mantenuto uguale)
    check_tpm_deps() {
        if ! command -v swtpm &>/dev/null || [ ! -f "/usr/lib/x86_64-linux-gnu/libtpms.so.0" ]; then
            log_info "INSTALLAZIONE DIPENDENZE TPM:"
            sudo apt update && sudo apt install -y swtpm swtpm-tools libtpms-dev libtpms0 \
            || die "Installazione dipendenze fallita"
            log_info "Dipendenze TPM installate con successo"
        fi
    }
    check_tpm_deps
    
    # Configurazione directory TPM
    # sudo mkdir -p "$WORKSPACE_TEMP_PATH" || die "Creazione directory TPM fallita"
    # sudo chown $USER:$(id -gn) "$WORKSPACE_TEMP_PATH" || die "Impossibile impostare owner directory"
    # sudo chmod 777 "$WORKSPACE_TEMP_PATH" || die "Impossibile impostare permessi directory"

    # Avvio swtpm con gestione PID
    log_debug "Avvio swtpm... "
    swtpm socket --tpmstate dir="$WORKSPACE_TEMP_PATH" \
      --ctrl type=unixio,path="$SWTPM_SOCKET_PATHFILE" \
      --log level=20 \
      --tpm2 \
      --daemon \
      --pid file="$SWTPM_PID_PATHFILE" 
    #   2>$SWTPM_LOG_PATHFILE &

    # Attesa socket con timeout
    for i in {1..15}; do
        if [ -S "$SWTPM_SOCKET_PATHFILE" ]; then
            log_debug "OK (Dopo ${i} tentativi)"
            chmod 777 "$SWTPM_SOCKET_PATHFILE" || die "Impossibile impostare permessi socket"
            break
        elif [ $i -eq 15 ]; then
            log_error "Timeout! Socket non creato"
            log_error "Ultimi 10 righe del log:"
            sudo tail -n 10 $SWTPM_LOG_PATHFILE
            die "Errore critico durante l'avvio di swtpm"
        fi
        sleep 0.2
    done

    log_info "Configurazione TPM completata"
}

cleanup_swtpm() {
    [ "$SWTPM_ENABLED" != "true" ] && return
    
    log_operation "Pulizia TPM ..."
    
    if sudo test -e "$SWTPM_PID_PATHFILE"; then
        log_debug "Terminazione processo: $(sudo cat "$SWTPM_PID_PATHFILE")"
        sudo kill -TERM "$(sudo cat "$SWTPM_PID_PATHFILE")" 2>/dev/null || true
        log_debug "Rimozione file PID: $SWTPM_PID_PATHFILE ... "
        sudo rm "$SWTPM_PID_PATHFILE"
    else
        log_debug "File PID non trovato: $SWTPM_PID_PATHFILE"
    fi    
    if sudo test -e "$SWTPM_SOCKET_PATHFILE"; then
        log_debug "Rimozione file SOCKET: $SWTPM_SOCKET_PATHFILE ... "
        sudo rm "$SWTPM_SOCKET_PATHFILE" 2>/dev/null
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