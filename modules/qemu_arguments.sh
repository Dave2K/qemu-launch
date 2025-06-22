# File: modules/qemu_arguments_ref.sh
# Descrizione: Funzioni per costruire argomenti QEMU.

add_qemu_args_by_builder() {
    local builder_func=$1
    local -n args_ref=$2
    local temp_args=()

    log_debug "Chiamo : $builder_func" 
    "$builder_func" temp_args
    args_ref+=("${temp_args[@]}")
}

prepare_qemu_arguments() {
    local -n qemu_arguments_ref=$1

    log_operation "Preparazione argomenti QEMU ..."

    local cpu_args="$VM_CPU_FEATURES"
    [[ -n "$HYPERV_FEATURES" ]] && cpu_args+=",$HYPERV_FEATURES"

    qemu_arguments_ref=(
        -name "$VM_NAME_SANITIZED"
        -machine "$VM_MACHINE_FEATURES"
        -cpu "$cpu_args"
        -smp "$VM_SMP_ARGUMENTS"
        -m "$VM_MEMORY_ALLOCATED"    
        -rtc base=localtime,clock=host
        -pidfile "$QEMU_PID_PATHFILE"
    )

    if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" != "true" ]]; then
        qemu_arguments_ref+=(
            -device virtio-balloon-pci,id=balloon0
        )
        log_debug "aggiunto virtio-balloon-pci"
    fi
    
    # disabilita suspend hibernity
    qemu_arguments_ref+=( -global ICH9-LPC.disable_s3=1 -global ICH9-LPC.disable_s4=1 )
    # seleziono tastiera italiana
    qemu_arguments_ref+=( -k it )
    # abilito SPICE
    qemu_arguments_ref+=( -spice $SPICE_PARAMS )

    # aggiungo controller USB
    qemu_arguments_ref+=(
        -usb
        -device qemu-xhci,id=$XHCI_QEMU_USB_ID
        -device nec-usb-xhci,id=$XHCI_NEC_USB_ID
    )
    # abilito servizi di cominucazione QEMU
    qemu_arguments_ref+=(
        -qmp unix:$QEMU_QMP_SOCKET_PATHFILE,server,nowait
        -monitor unix:$QEMU_MONITOR_SOCKET_PATHFILE,server,nowait        
    )

    # aggiungo il resto
    local qemu_builders=(
        build_qemu_usb_args
        build_qemu_input_args
        build_qemu_device_args
        build_qemu_graphic_args
        build_qemu_network_args
        build_qemu_audio_args
        build_qemu_hugepages_args
        build_qemu_share_args
        build_qemu_cpu-pinning_args
        build_qemu_swtpm_args
    )
    for builder in "${qemu_builders[@]}"; do
        add_qemu_args_by_builder "$builder" qemu_arguments_ref
    done

    # extra
    [ "$QEMU_BOOT_MENU_ENABLED" = "true" ] && qemu_arguments_ref+=( -boot menu=on )
    [ "$QEMU_DAEMONIZE" = "true" ] && qemu_arguments_ref+=( -daemonize)
    [ "$QEMU_NODEFAULTS" = "true" ] && qemu_arguments_ref+=( -nodefaults)
    [ "$QEMU_WINDOW" = "true" ] && qemu_arguments_ref+=( -display gtk,gl=on,show-cursor=on)
    [ "$DISPLAY_SPICEAPP" = "true" ] && qemu_arguments_ref+=( -display spice-app)
    [ "$QEMU_LOG_ENABLED" = "true" ] && qemu_arguments_ref+=( -D $QEMU_LOG_PATHFILE -d guest_errors)

    log_success "Preparazione argomenti QEMU completata" 
}

