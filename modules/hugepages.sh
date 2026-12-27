# File: modules/hugepages.sh

# Lock condiviso tra tutte le istanze del launcher: protegge le operazioni
# read/modify/write sul contatore globale nr_hugepages.
_hugepages_lock_acquire() {
    local lock_file="/run/lock/qemu-launch-hugepages.lock"

    sudo touch "$lock_file" || return 1
    sudo chown root:kvm "$lock_file" || return 1
    sudo chmod 0660 "$lock_file" || return 1
    exec {HUGEPAGES_LOCK_FD}<> "$lock_file" || return 1
    if ! flock -x "$HUGEPAGES_LOCK_FD"; then
        exec {HUGEPAGES_LOCK_FD}>&-
        unset HUGEPAGES_LOCK_FD
        return 1
    fi
}

_hugepages_lock_release() {
    if [[ -n "${HUGEPAGES_LOCK_FD:-}" ]]; then
        flock -u "$HUGEPAGES_LOCK_FD" || true
        exec {HUGEPAGES_LOCK_FD}>&-
        unset HUGEPAGES_LOCK_FD
    fi
}

setup_hugepages() {
    [ "$HUGEPAGES_ENABLED" != "true" ] && return

    log_operation "Configurazione Hugepages ..."

    local mem_kb pages_request mem_mb mem_gb
    mem_kb=$(convert_to_kb "$VM_MEMORY_REQUEST") || return 1
    pages_request=$((mem_kb / HUGEPAGES_PAGE_SIZE_KB))
    if (( pages_request <= 0 )); then
        log_error "Richiesta HugePages non valida: $pages_request pagine."
        return 1
    fi

    mem_mb=$(kb_to_mb "$mem_kb")
    mem_gb=$(kb_to_gb "$mem_kb")
    log_debug "Richiesta memoria: ${mem_kb} kB = ${mem_mb} MB = ${mem_gb} GB → $pages_request pagine da ${HUGEPAGES_PAGE_SIZE_KB} kB"

    if ! _hugepages_lock_acquire; then
        log_error "Impossibile acquisire il lock globale HugePages."
        return 1
    fi

    local current_target current_total new_total total_allocated
    current_target=$(cat "$HUGEPAGES_ALLOC_PATHFILE" 2>/dev/null) || current_target=""
    current_total=$(awk '/^HugePages_Total:/ {print $2}' /proc/meminfo 2>/dev/null) || current_total=""
    if [[ ! "$current_target" =~ ^[0-9]+$ || ! "$current_total" =~ ^[0-9]+$ ]]; then
        _hugepages_lock_release
        log_error "Impossibile leggere i contatori HugePages correnti."
        return 1
    fi

    new_total=$((current_target + pages_request))
    log_debug "Impostazione nr_hugepages a $new_total (precedente: $current_target)"
    if ! echo "$new_total" | sudo tee "$HUGEPAGES_ALLOC_PATHFILE" >/dev/null; then
        _hugepages_lock_release
        log_error "ERRORE CRITICO: Impossibile scrivere in $HUGEPAGES_ALLOC_PATHFILE"
        return 1
    fi

    HUGEPAGES_PAGES_RESERVED=$pages_request
    total_allocated=$(awk '/^HugePages_Total:/ {print $2}' /proc/meminfo 2>/dev/null) || total_allocated=""
    if [[ ! "$total_allocated" =~ ^[0-9]+$ ]]; then
        _hugepages_lock_release
        log_error "Impossibile verificare il totale HugePages dopo l'allocazione."
        cleanup_hugepages
        return 1
    fi

    HUGEPAGES_PAGES_ALLOCATED=$((total_allocated - current_total))
    if (( HUGEPAGES_PAGES_ALLOCATED < 0 )); then
        HUGEPAGES_PAGES_ALLOCATED=0
    fi
    _hugepages_lock_release

    local pages_tolerated=$((pages_request * (100 - HUGEPAGES_ALLOC_TOLERANCE_PERCENT) / 100))
    if [ "$HUGEPAGES_PAGES_ALLOCATED" -lt "$pages_tolerated" ]; then
        log_error "Allocazione insufficiente: $HUGEPAGES_PAGES_ALLOCATED < soglia di tolleranza ($pages_tolerated)"
        cleanup_hugepages
        HUGEPAGES_ALLOCATION_SUCCESS=false
        return 1
    fi

    log_debug "Allocazione accettata: $HUGEPAGES_PAGES_ALLOCATED pagine (soglia: $pages_tolerated)"
    HUGEPAGES_ALLOCATION_SUCCESS=true

    local mem_alloc_kb=$((HUGEPAGES_PAGES_ALLOCATED * HUGEPAGES_PAGE_SIZE_KB))
    local mem_alloc_mb=$((mem_alloc_kb / 1024))
    VM_MEMORY_ALLOCATED="${mem_alloc_mb}M"
    log_debug "Memoria allocata effettiva: ${VM_MEMORY_ALLOCATED}"

    local mem_request_mb=$((mem_kb / 1024))
    if [ "$mem_request_mb" -ne "$mem_alloc_mb" ]; then
        log_warn "⚠️  ATTENZIONE: la memoria allocata (${VM_MEMORY_ALLOCATED}) è diversa da quella richiesta (${mem_request_mb}M)"
    fi

    log_debug "HugePages allocate: $HUGEPAGES_PAGES_ALLOCATED pagine"
    log_debug "Creazione/permessi /dev/hugepages"
    sudo mkdir -p /dev/hugepages || { cleanup_hugepages; return 1; }
    sudo chmod 770 /dev/hugepages || { cleanup_hugepages; return 1; }
    sudo chown root:kvm /dev/hugepages || { cleanup_hugepages; return 1; }

    log_success "Configurazione Hugepages completata"
}

cleanup_hugepages() {
    [ "$HUGEPAGES_ENABLED" != "true" ] && return
    if [[ ! "${HUGEPAGES_PAGES_RESERVED:-0}" =~ ^[0-9]+$ ]] || (( HUGEPAGES_PAGES_RESERVED == 0 )); then
        return 0
    fi

    log_info "Deallocazione HugePages..."

    if ! _hugepages_lock_acquire; then
        log_error "Impossibile acquisire il lock globale HugePages: prenotazione conservata."
        return 1
    fi

    local current_pages new_total reserved
    current_pages=$(cat "$HUGEPAGES_ALLOC_PATHFILE" 2>/dev/null) || current_pages=""
    reserved="${HUGEPAGES_PAGES_RESERVED:-0}"
    if [[ ! "$current_pages" =~ ^[0-9]+$ || ! "$reserved" =~ ^[0-9]+$ ]]; then
        _hugepages_lock_release
        log_error "Contatori HugePages non validi: prenotazione conservata."
        return 1
    fi

    new_total=$((current_pages - reserved))
    if (( new_total < 0 )); then
        log_warn "Il contatore HugePages è inferiore alla prenotazione; imposto nr_hugepages a 0."
        new_total=0
    fi

    if ! echo "$new_total" | sudo tee "$HUGEPAGES_ALLOC_PATHFILE" >/dev/null; then
        _hugepages_lock_release
        log_error "Impossibile aggiornare $HUGEPAGES_ALLOC_PATHFILE; prenotazione conservata."
        return 1
    fi

    _hugepages_lock_release
    HUGEPAGES_PAGES_ALLOCATED=0
    HUGEPAGES_PAGES_RESERVED=0
    HUGEPAGES_ALLOCATION_SUCCESS=false
    log_info "Deallocazione HugePages completata"
}


build_qemu_hugepages_args() {
    [ "$HUGEPAGES_ENABLED" != "true" ] && return

    local -n args_ref=$1
    args_ref=()
    
    if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" == "true" ]]; then    
        # local cpu_last_index=$(( VM_SMP_CORES - 1 ))

        # args_ref+=(
        #     -object "memory-backend-file,id=mem-numa0,size=${VM_MEMORY_ALLOCATED},mem-path=/dev/hugepages,prealloc=on,share=on"
        #     -numa node,cpus=0-$cpu_last_index,memdev=mem-numa0
        # )
        
        args_ref+=(
            -object "memory-backend-file,id=mem-numa0,size=${VM_MEMORY_ALLOCATED},mem-path=/dev/hugepages,prealloc=on,share=on"
            -numa node,memdev=mem-numa0
        )
    fi
}