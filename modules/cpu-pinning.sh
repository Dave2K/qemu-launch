# File: modules/cpu-pinning.sh
# Descrizione: Gestione CPU cpu-pinning con supporto automatico o manuale

build_qemu_cpu-pinning_args() {
    local -n args_ref=$1
    args_ref=()

    if [[ "$VM_CPU_PINNING_MODE" == "off" ]]; then
        return 0
    fi

    # local total_vcpus=$(( VM_SMP_CORES * VM_SMP_THREADS * VM_SMP_SOCKETS ))
    local total_vcpus=$(get_total_vcpus)

    if [[ "$VM_CPU_PINNING_MODE" == "auto" ]]; then
        if ! generate_auto_cpu-pinning_map "$total_vcpus" CPU_PINNING_MAP; then
            log_error "Generazione automatica della mappa di cpu-pinning fallita"
            return 1
        fi
    fi

    if [[ -z "$CPU_PINNING_MAP" ]]; then
        log_warn "Nessuna mappa di cpu-pinning definita"
        return 0
    fi

    IFS=';' read -ra mappings <<< "$CPU_PINNING_MAP"
    for map in "${mappings[@]}"; do
        if [[ "$map" =~ ^([0-9]+):([0-9,]+)$ ]]; then
            local vcpu="${BASH_REMATCH[1]}"
            local pcpus="${BASH_REMATCH[2]}"
            args_ref+=("-vcpu" "vcpu=$vcpu,affinity=$pcpus")
        else
            log_warn "Voce di mappatura non valida: $map"
        fi
    done
}

function generate_auto_cpu-pinning_map() {
    local total_vcpus=$1
    local -n _map_ref=$2
    
    log_operation "Generazione automatica cpu-pinning CPU per $total_vcpus vCPUs ..."
    
    # Ottieni informazioni topologia CPU
    local topology_info
    topology_info=$(lscpu -p=CPU,CORE,SOCKET,NODE | grep -v '^#')
    
    # Array per raggruppare CPU per core fisico
    declare -A core_map
    declare -A socket_map
    
    while IFS=',' read -r cpu core socket node; do
        core_map["${socket}-${core}"]+="$cpu,"
        socket_map[$socket]+="$cpu,"
    done <<< "$topology_info"
    
    # Strategia di allocazione basata su:
    # 1. Utilizza core fisici interi quando possibile
    # 2. Mantieni vCPUs dello stesso core virtuale sullo stesso core fisico
    # 3. Distribuisci su socket multipli se necessario
    
    local allocation=""
    local vcpu_index=0
    
    # Prova prima con core fisici completi
    for socket in "${!socket_map[@]}"; do
        local socket_cpus=($(tr ',' ' ' <<< ${socket_map[$socket]}))
        
        for core_key in "${!core_map[@]}"; do
            if [[ "$core_key" == "$socket"-* ]]; then
                local core_cpus=($(tr ',' ' ' <<< ${core_map[$core_key]}))
                local num_threads=${#core_cpus[@]}
                
                if (( vcpu_index < total_vcpus && num_threads >= VM_SMP_THREADS )); then
                    local pinned_cpus=$(IFS=,; echo "${core_cpus[*]:0:VM_SMP_THREADS}")
                    allocation+="${vcpu_index}:${pinned_cpus};"
                    ((vcpu_index += VM_SMP_THREADS))
                    
                    log_debug "Assegnato core fisico $core_key (CPU: ${pinned_cpus})"
                fi
            fi
        done
    done
    
    # Se necessario, completa con CPU singole
    if (( vcpu_index < total_vcpus )); then
        log_warn "Topologia complessa - utilizzo CPU singole per cpu-pinning residuo"
        
        while IFS=',' read -r cpu core socket node; do
            if (( vcpu_index < total_vcpus )); then
                allocation+="${vcpu_index}:${cpu};"
                ((vcpu_index++))
            fi
        done <<< "$topology_info"
    fi
    
    _map_ref="${allocation%;}"
    log_success "Mappa cpu-pinning generata: ${_map_ref}"
}