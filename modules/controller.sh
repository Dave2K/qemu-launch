# File: modules/controller.sh

build_qemu_controller_args() {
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
                args_ref+=("-device" "nvme,drive=$id,serial=${key}_nvme")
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