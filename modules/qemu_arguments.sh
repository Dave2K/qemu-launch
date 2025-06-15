# File: modules/qemu_arguments.sh
# Descrizione: Funzioni per costruire argomenti QEMU.

add_qemu_storage_args() {
    local -n args_ref=$1
    local storage_args=()

    build_storage_arguments storage_args
    args_ref+=("${storage_args[@]}")
}

add_qemu_share_args() {
    local -n args_ref=$1
    local share_args=()

    build_qemu_share_args share_args
    args_ref+=("${share_args[@]}")
}

add_qemu_pinning_args() {
    local -n args_ref=$1
    local pinning_args=()

    build_cpu_pinning_args pinning_args
    args_ref+=("${pinning_args[@]}")
}

add_qemu_tpm_args() {
    local -n args_ref=$1
    local tpm_args=()
    
    build_swtpm_args tpm_args
    args_ref+=("${tpm_args[@]}")
}

add_qemu_controller_args() {
    local -n args_ref=$1
    local controller_args=()
    
    build_controller_args controller_args
    args_ref+=("${controller_args[@]}")
}

add_qemu_input_args() {
    local -n args_ref=$1
    local input_args=()

    build_qemu_input_args input_args
    args_ref+=("${input_args[@]}")
}

add_qemu_graphic_args() {
    local -n args_ref=$1
    local graphic_args=()

    build_qemu_graphic_args graphic_args
    args_ref+=("${graphic_args[@]}")
}

add_qemu_hugepages_args() {
    local -n args_ref=$1
    local hugepages_args=()

    build_qemu_hugepages_args hugepages_args
    args_ref+=("${hugepages_args[@]}")
}

add_qemu_usb_args() {
    local -n args_ref=$1
    local usb_args=()

    build_qemu_usb_args usb_args
    args_ref+=("${usb_args[@]}")
}

prepare_qemu_arguments() {
    log_debug "Preparazione argomenti QEMU ..."

    local cpu_args="$CPU_FEATURES"
    [[ -n "$HYPERV_FEATURES" ]] && cpu_args+=",$HYPERV_FEATURES"

    QEMU_ARGUMENTS=(
        -machine "$MACHINE_FEATURES"
        -cpu "$cpu_args"
        -smp "$SMP_ARGUMENTS"
        -m "$MEMORY_ALLOCATED"
                
        -device qemu-xhci,id=xhci
        -device nec-usb-xhci,id=nec-xhci

        -rtc base=localtime,clock=host
        -k it
        
        -pidfile "$QEMU_PID_PATHFILE"
        -qmp unix:$QMP_SOCKET_PATHFILE,server,nowait
        -monitor unix:$MONITOR_SOCKET_PATHFILE,server,nowait
        
        -spice $SPICE_PARAMS
    )

    add_qemu_input_args QEMU_ARGUMENTS
    add_qemu_graphic_args QEMU_ARGUMENTS
    add_qemu_storage_args QEMU_ARGUMENTS
    add_qemu_controller_args QEMU_ARGUMENTS
    add_qemu_usb_args QEMU_ARGUMENTS
    add_qemu_share_args QEMU_ARGUMENTS
    add_qemu_pinning_args QEMU_ARGUMENTS
    add_qemu_tpm_args QEMU_ARGUMENTS
    add_qemu_hugepages_args QEMU_ARGUMENTS
    if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" != "true" ]]; then
        QEMU_ARGUMENTS+=(
            -device virtio-balloon-pci,id=balloon0
        )
        log_debug "aggiunto virtio-balloon-pci"
    fi

    # Nome VM e boot
    # [ -n "$VM_NAME" ] && QEMU_ARGUMENTS+=( -name "$VM_NAME")
    [ "$BOOT_MENU" = "true" ] && QEMU_ARGUMENTS+=( -boot menu=on)
    [ "$QEMU_WINDOW" = "true" ] && QEMU_ARGUMENTS+=( -display gtk,gl=on,show-cursor=on)
    [ "$DAEMONIZE_ENABLED" = "true" ] && QEMU_ARGUMENTS+=( -daemonize)

    log_debug "Preparazione argomenti QEMU completata" 
}
