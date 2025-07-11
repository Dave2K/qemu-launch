# File: modules/hugepages.sh

setup_hugepages() {
    [ "$HUGEPAGES_ENABLED" != "true" ] && return

    log_operation "Configurazione Hugepages ..."

    local mem_kb=$(convert_to_kb "$VM_MEMORY_REQUEST")
    local pages_request=$((mem_kb / HUGEPAGES_PAGE_SIZE_KB))

    local mem_mb=$(kb_to_mb "$mem_kb")
    local mem_gb=$(kb_to_gb "$mem_kb")
    log_debug "Richiesta memoria: ${mem_kb} kB = ${mem_mb} MB = ${mem_gb} GB → $pages_request pagine da ${HUGEPAGES_PAGE_SIZE_KB} kB"

    local current_pages=$(cat "$HUGEPAGES_ALLOC_PATHFILE")
    log_debug "Pagine HugePages attuali: $current_pages"

    local new_total=$((current_pages + pages_request))
    log_debug "Impostazione nr_hugepages a $new_total"

    if ! echo "$new_total" | sudo tee "$HUGEPAGES_ALLOC_PATHFILE" >/dev/null; then
        log_error "ERRORE CRITICO: Impossibile scrivere in $HUGEPAGES_ALLOC_PATHFILE"
        die
    fi

    local total_allocated=$(grep HugePages_Total /proc/meminfo | awk '{print $2}')
    HUGEPAGES_PAGES_ALLOCATED=$((total_allocated - current_pages))

    local pages_tolerated=$((pages_request * (100 - HUGEPAGES_ALLOC_TOLERANCE_PERCENT) / 100))

    if [ "$HUGEPAGES_PAGES_ALLOCATED" -lt "$pages_tolerated" ]; then
        log_error "Allocazione insufficiente: $HUGEPAGES_PAGES_ALLOCATED < soglia di tolleranza ($pages_tolerated)"
        cleanup_hugepages
        HUGEPAGES_ALLOCATION_SUCCESS=false
        return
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

    log_info "Deallocazione HugePages... "
    
    # Calcolo richieste
    local current_pages=$(cat "$HUGEPAGES_ALLOC_PATHFILE")
    log_debug "Valore attuale in $HUGEPAGES_ALLOC_PATHFILE: $current_pages"

    log_debug "Valore da sottrarre (HUGEPAGES_PAGES_ALLOCATED): $HUGEPAGES_PAGES_ALLOCATED"

    local new_total=$((current_pages - HUGEPAGES_PAGES_ALLOCATED))
    if [ "$new_total" -lt 0 ]; then
        log "Risultato negativo: $new_total, imposto il valore a 0"
        new_total=0
    fi

    echo "$new_total" | sudo tee "$HUGEPAGES_ALLOC_PATHFILE" >/dev/null
    log_debug "Nuovo valore scritto in $HUGEPAGES_ALLOC_PATHFILE: $new_total"

    HUGEPAGES_PAGES_ALLOCATED=0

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