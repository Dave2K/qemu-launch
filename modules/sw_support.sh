# File: modules/sw_support.sh
# Descrizione: Verifica pacchetti e moduli kernel.

function check_bin() {
    if [[ -z "$1" ]]; then
        log_error "check_bin: nessun parametro passato"
        return 1
    fi

    local bin_path=$1
    if [[ "$bin_path" == */* ]]; then
        log_debug "Controllo eseguibile (path): $bin_path"
        if [[ -x "$bin_path" ]]; then
            return 0
        else
            return 1
        fi
    else
        log_debug "Controllo eseguibile (PATH): $bin_path"
        if command -v "$bin_path" >/dev/null 2>&1; then
            return 0
        else
            return 1
        fi
    fi
}

function check_packages() {
    if [[ -z "$1" ]]; then
        log_error "check_packages: nessun array associativo passato"
        die
    fi

    local -n pkgs=$1
    local missing_pkgs=()

    log_debug "Controllo pacchetti software richiesti ..."

    for exe in "${!pkgs[@]}"; do
        if ! check_bin "$exe"; then
            log_error "Manca eseguibile: $exe (pacchetto: ${pkgs[$exe]})"
            missing_pkgs+=("${pkgs[$exe]}")
        else
            log_debug "Trovato eseguibile: $exe"
        fi
    done

    if (( ${#missing_pkgs[@]} > 0 )); then
        log_error "Pacchetti mancanti:"
        for p in "${missing_pkgs[@]}"; do
            echo "  - $p"
        done
        echo
        log_operation "Per installarli esegui:"
        log_error "sudo apt install ${missing_pkgs[*]}"
        die
    else
        log_debug "Tutti i pacchetti richiesti sono presenti."
        return 0
    fi
}

verify_sudo_privileges() {
    log_operation "Verifica privilegi sudo senza password ..."
    if ! sudo -n true 2>/dev/null; then
        log_error "Utente non abilitato a sudo senza password!"
        die
    fi
    log_success "Verifica privilegi sudo senza password completata"
}

load_kernel_modules() {
    local modules=("$@")
    log_operation "Verifica moduli kernel caricati  ..."

    for mod in "${modules[@]}"; do
        log_debug " > Modulo $mod ..."
        if grep -q "$mod" /proc/modules; then
            log_debug "   Già caricato"
        else
            log_debug "   Caricamento modulo $mod ..."
            if ! sudo modprobe "$mod"; then
                log_error "Caricamento modulo $mod fallito!"
                die
            fi
            log_debug "   Modulo caricato"
        fi
    done
    log_success "Verifica moduli kernel caricati completata"
}

verify_kernel_modules() {
    log_operation "Verifica moduli kernel ..."

    local kernel_modules=(kvm)

    # Verifica se HOST_INFO è stato popolato
    if [[ -z "${HOST_INFO['cpu_vendor']:-}" ]]; then
        log_error "Dati detect_host_info non rilevati!"
        die
    fi

    local vendor="${HOST_INFO['cpu_vendor']}"
    case "$vendor" in
        intel) kernel_modules+=("kvm_intel") ;;
        amd)   kernel_modules+=("kvm_amd") ;;
        *)
            log_warn "Vendor CPU sconosciuto: $vendor"
            # Prova a caricare entrambi i moduli
            kernel_modules+=("kvm_intel" "kvm_amd")
            ;;
    esac

    if [[ "$VIRTIOFS_ENABLED" == "true" ]]; then
        log_debug "VIRTIOFS_ENABLED=true: aggiunta moduli virtiofs"
        kernel_modules+=(
            "virtiofs"
            "vhost"
        )
    fi

    load_kernel_modules "${kernel_modules[@]}"

    log_success "Verifica moduli kernel completata"
}

verify_spice_client() {
    # QEMU -display spice-app delega l'apertura della sessione al gestore URI
    # desktop: non basta che il backend SPICE sia compilato in QEMU.
    log_operation "Verifica client SPICE ..."

    if ! check_bin remote-viewer; then
        log_error "Client SPICE non installato o non disponibile nel PATH."
        log_error "Installa il pacchetto richiesto: sudo apt install virt-viewer"
        die
    fi

    local version major
    if ! version="$(remote-viewer --version 2>/dev/null)"; then
        log_error "Impossibile ottenere la versione di remote-viewer."
        die
    fi
    # Le versioni localizzate possono riportare "versione 11.0" anziché
    # "version 11.0": estrai il numero senza dipendere dalla lingua.
    if [[ "$version" =~ ([0-9]+)(\.[0-9]+)? ]]; then
        major="${BASH_REMATCH[1]}"
    else
        major=""
    fi
    if [[ ! "$major" =~ ^[0-9]+$ ]] || (( major < 8 )); then
        log_error "Versione remote-viewer non compatibile: ${version:-sconosciuta}"
        log_error "È richiesta la versione 8.0 o successiva."
        log_error "Aggiorna il pacchetto virt-viewer."
        die
    fi

    if ! command -v gio >/dev/null 2>&1; then
        log_error "Comando gio non disponibile: impossibile verificare il gestore URI SPICE."
        log_error "Verifica l'installazione di GLib/GIO (pacchetto libglib2.0-bin)."
        die
    fi

    local handler_info
    if ! handler_info="$(gio mime x-scheme-handler/spice+unix 2>&1)"; then
        log_error "Impossibile verificare il gestore URI SPICE."
        log_error "Dettaglio: $(head -n1 <<< "$handler_info")"
        die
    fi
    if ! grep -m1 -q 'remote-viewer.desktop' <<< "$handler_info"; then
        log_error "Nessun gestore predefinito compatibile per lo schema spice+unix."
        log_error "Installa/aggiorna virt-viewer e verifica l'associazione desktop di remote-viewer."
        log_error "Dettaglio: $(head -n1 <<< "$handler_info")"
        die
    fi

    log_success "Client SPICE ${version} e gestore URI spice+unix disponibili"
}

function verify_dependencies() {
    log_operation "Controllo dipendenze principali ..."

    declare -A deps=(
        ["groups"]="coreutils"  # Per il comando groups
        ["pgrep"]="procps"     # Ricerca delle istanze QEMU senza PID file
    )

    if [[ -x "$QEMU_BIN_PATHFILE" ]]; then
        :
    elif command -v "$QEMU_BIN_PATHFILE" >/dev/null 2>&1; then
        :
    else
        log_error "Binario QEMU non disponibile o non eseguibile: $QEMU_BIN_PATHFILE"
        return 1
    fi

    if [[ "${DISPLAY_REMOTE_VIEWER:-false}" == "true" && "$QEMU_DAEMONIZE" != "true" ]]; then
        log_error "DISPLAY_REMOTE_VIEWER=true richiede QEMU_DAEMONIZE=true."
        return 1
    fi

    if [[ "$SWTPM_ENABLED" == "true" ]] && ! command -v swtpm >/dev/null 2>&1; then
        log_error "swtpm richiesto ma non disponibile nel PATH."
        return 1
    fi

    if [[ "$VIRTIOFS_ENABLED" == "true" ]]; then
        deps["$VIRTIOFSD_BIN_PATHFILE"]="virtiofsd"
    fi

    if [[ "$VM_CPU_PINNING_MODE" == "auto" ]]; then
        deps["lscpu"]="util-linux"
    fi

    check_packages deps

    if [[ "${DISPLAY_SPICEAPP:-false}" == "true" && "${QEMU_WINDOW:-false}" == "true" ]]; then
        verify_spice_client
    elif [[ "${DISPLAY_REMOTE_VIEWER:-false}" == "true" ]]; then
        log_operation "Verifica client Remote Viewer ..."
        if ! check_bin remote-viewer; then
            log_error "Client Remote Viewer non installato o non disponibile nel PATH."
            log_error "Installa il pacchetto richiesto: sudo apt install virt-viewer"
            die
        fi
        log_success "Client Remote Viewer disponibile"
    fi

    log_success "Controllo dipendenze principali verificati"
}