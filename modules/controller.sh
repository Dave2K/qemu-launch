# File: modules/controller.sh

build_qemu_controller_args2() {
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

# ... codice esistente ...

build_qemu_controller_args() {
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