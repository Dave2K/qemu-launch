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

function verify_dependencies() {
    log_operation "Controllo dipendenze principali ..."

    declare -A deps=(
        # ["qemu-system-x86_64"]="qemu-system-x86"
        ["remote-viewer"]="virt-viewer"
        ["groups"]="coreutils"  # Per il comando groups
    )

    if [[ "$VIRTIOFS_ENABLED" == "true" ]]; then
        deps["$VIRTIOFSD_BIN_PATHFILE"]="virtiofsd"
    fi

    if [[ "$VM_CPU_PINNING_MODE" == "auto" ]]; then
        deps["lscpu"]="util-linux"
    fi

    check_packages deps

    log_success "Controllo dipendenze principali verificati"
}