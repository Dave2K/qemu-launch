# File: modules/controller.sh

build_qemu_controller_args_ORIGINALE() {
    local -n args_ref=$1
    args_ref=()
    
    declare -A type_map=(
        [scsi]="virtio-scsi-pci,id=scsi_ctrl"
        [sata]="ahci,id=ahci"
        [nvme]="nvme,id=nvme_ctrl"
    )

    # Crea controller necessari
    for type in "${!type_map[@]}"; do
        for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
            declare -A params
            parse_params params "${VM_STORAGE_FINAL[$key]}"
            [[ "${params["type"]}" == "$type" ]] && {
                args_ref+=("-device" "${type_map[$type]}")
                log_debug "Creato controller per $type"
                break
            }
        done
    done

    # Collega dispositivi ai controller
    local sata_unit=0
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local id=${params["id"]}
        
        case "$type" in
            scsi)
                args_ref+=("-device" "scsi-hd,drive=$id,bus=scsi_ctrl.0")
                ;;
            sata)
                args_ref+=("-device" "ide-hd,drive=$id,bus=ahci.0,unit=$sata_unit")
                ((sata_unit++))
                ;;
            nvme)
                args_ref+=("-device" "nvme-ns,drive=$id,bus=nvme_ctrl.0")
                ;;
            virtio)
                args_ref+=("-device" "virtio-blk-pci,drive=$id")
                ;;
            ide)
                args_ref+=("-device" "ide-hd,drive=$id")
                ;;
        esac
        log_debug "Collegato dispositivo $type: $id"

    done
}

build_qemu_controller_args_PROBLEMI_CON_SATA() {
    local -n args_ref=$1
    args_ref=()
    
    # Inizializza l'array associativo
    declare -A controllers_created=()

    # Crea controller necessari
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        
        # Crea il controller SOLO se non è stato già creato
        if [[ -z "${controllers_created[$type]:-}" ]]; then
            case "$type" in
                scsi)
                    args_ref+=("-device" "virtio-scsi-pci,id=scsi_ctrl")
                    ;;
                sata)
                    args_ref+=("-device" "ahci,id=ahci")
                    ;;
                nvme)
                    local serial="${params["serial"]:-${VM_NAME_SANITIZED}_nvme_ctrl}"
                    local max_ioqpairs="${params["max_ioqpairs"]:-1}"
                    args_ref+=("-device" "nvme,id=nvme_ctrl,serial=$serial,max_ioqpairs=$max_ioqpairs")
                    ;;
            esac
            controllers_created[$type]=1
            log_debug "Creato controller per $type"
        fi
    done

    # Collega dispositivi ai controller
    local sata_unit=0
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local id=${params["id"]}
        
        case "$type" in
            scsi)
                args_ref+=("-device" "scsi-hd,drive=$id,bus=scsi_ctrl.0")
                ;;
            sata)
                args_ref+=("-device" "ide-hd,drive=$id,bus=ahci.0,unit=$sata_unit")
                ((sata_unit++))
                ;;
            nvme)
                args_ref+=("-device" "nvme-ns,drive=$id,bus=nvme_ctrl")
                ;;
            virtio)
                args_ref+=("-device" "virtio-blk-pci,drive=$id")
                ;;
            ide)
                args_ref+=("-device" "ide-hd,drive=$id")
                ;;
        esac
        log_debug "Collegato dispositivo $type: $id"
    done
}

build_qemu_controller_args_BUG_ORDINE_CICLI() {
    local -n args_ref=$1
    args_ref=()
    declare -A controllers_created=()
    
    # Fase 1: Crea SOLO i controller necessari (scsi, sata, nvme)
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        
        # Ignora tipi che non richiedono controller
        [[ "$type" != "scsi" && "$type" != "sata" && "$type" != "nvme" ]] && continue
        
        # Crea il controller SOLO se non è stato già creato
        if [[ -z "${controllers_created[$type]:-}" ]]; then
            case "$type" in
                scsi)
                    args_ref+=(" -device" "virtio-scsi-pci,id=scsi_ctrl")
                    ;;
                sata)
                    local port="${params["port"]:-0}"
                    args_ref+=(" -device" "ide-hd,drive=$id,bus=ahci.$port")
                    ;;
                nvme)
                    local serial="${params["serial"]:-${VM_NAME_SANITIZED}_nvme_ctrl}"
                    local max_ioqpairs="${params["max_ioqpairs"]:-1}"
                    args_ref+=(" -device" "nvme,id=nvme_ctrl,serial=$serial,max_ioqpairs=$max_ioqpairs")
                    ;;
                 *)
                    die "Controller "$type" non riconosciuto"
                    ;;
            esac
            controllers_created[$type]=1
            log_debug "Creato controller per $type"
        fi
    done

    # Fase 2: Collega tutti i dispositivi
    local sata_unit=0
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local id=${params["id"]}
        
        case "$type" in
            scsi)
                args_ref+=("-device" "scsi-hd,drive=$id,bus=scsi_ctrl.0")
                ;;
            sata)
                args_ref+=("-device" "ide-hd,drive=$id,bus=ahci.0,unit=$sata_unit")
                ((sata_unit++))
                ;;
            nvme)
                args_ref+=("-device" "nvme-ns,drive=$id,bus=nvme_ctrl")
                ;;
            virtio)
                args_ref+=("-device" "virtio-blk-pci,drive=$id")
                ;;
            ide)
                args_ref+=("-device" "ide-hd,drive=$id")
                ;;
            cdrom)
                # Gestito direttamente dalla drive, nessun device aggiuntivo
                ;;
            ovmf-code|ovmf-vars)
                # Già gestito dalle drive, nessun device aggiuntivo
                ;;
            *)
                die "Disco "$type" non riconosciuto"
                ;;
        esac
        log_debug "Collegato dispositivo $type: $id"
    done
}

build_qemu_controller_args() {
    local -n args_ref=$1
    args_ref=()
    declare -A controllers_created=()
    
    # Fase 1: Crea SOLO i controller necessari (scsi, sata, nvme)
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        
        # Ignora tipi che non richiedono controller
        [[ "$type" != "scsi" && "$type" != "sata" && "$type" != "nvme" ]] && continue
        
        # Crea il controller SOLO se non è stato già creato
        if [[ -z "${controllers_created[$type]:-}" ]]; then
            case "$type" in
                scsi)
                    args_ref+=("-device" "virtio-scsi-pci,id=scsi_ctrl")
                    ;;
                sata)
                    args_ref+=("-device" "ahci,id=ahci")
                    ;;
                nvme)
                    local serial="${params["serial"]:-${VM_NAME_SANITIZED}_nvme_ctrl}"
                    local max_ioqpairs="${params["max_ioqpairs"]:-1}"
                    args_ref+=("-device" "nvme,id=nvme_ctrl,serial=$serial,max_ioqpairs=$max_ioqpairs")
                    ;;
            esac
            controllers_created[$type]=1
            log_debug "Creato controller per $type"
        fi
    done

    # Fase 2: Collega tutti i dispositivi
    for key in "${VM_STORAGE_FINAL_KEYS[@]}"; do
        declare -A params
        parse_params params "${VM_STORAGE_FINAL[$key]}"
        local type=${params["type"]}
        local id=${params["id"]}
        
        case "$type" in
            scsi)
                args_ref+=("-device" "scsi-hd,drive=$id,bus=scsi_ctrl.0")
                ;;
            sata)
                local port="${params["port"]:-0}"
                args_ref+=("-device" "ide-hd,drive=$id,bus=ahci.${port}")
                ;;
            nvme)
                args_ref+=("-device" "nvme-ns,drive=$id,bus=nvme_ctrl")
                ;;
            virtio)
                args_ref+=("-device" "virtio-blk-pci,drive=$id")
                ;;
            ide)
                args_ref+=("-device" "ide-hd,drive=$id")
                ;;
            cdrom)
                # Gestito direttamente dalla drive, nessun device aggiuntivo
                ;;
            ovmf-code|ovmf-vars)
                # Già gestito dalle drive, nessun device aggiuntivo
                ;;
        esac
        log_debug "Collegato dispositivo $type: $id"
    done
}