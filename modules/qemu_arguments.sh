    # File: modules/qemu_arguments.sh
    # Descrizione: Funzioni per costruire argomenti QEMU.

    add_qemu_args_by_builder() {
        local builder_func=$1
        local -n args_ref=$2
        local temp_args=()

        "$builder_func" temp_args
        args_ref+=("${temp_args[@]}")
    }

    prepare_qemu_arguments() {
        log_debug "Preparazione argomenti QEMU ..."

        local cpu_args="$VM_CPU_FEATURES"
        [[ -n "$HYPERV_FEATURES" ]] && cpu_args+=",$HYPERV_FEATURES"

        QEMU_ARGUMENTS=(
            -name "$VM_NAME_SANITIZED"
            -machine "$VM_MACHINE_FEATURES"
            -cpu "$cpu_args"
            -smp "$VM_SMP_ARGUMENTS"
            -m "$VM_MEMORY_ALLOCATED"
                    
            -device qemu-xhci,id=xhci-qemu-usb
            -device nec-usb-xhci,id=xhci-nec-usb

            -rtc base=localtime,clock=host
            -k it
            
            -pidfile "$QEMU_PID_PATHFILE"
            -qmp unix:$QEMU_QMP_SOCKET_PATHFILE,server,nowait
            -monitor unix:$QEMU_MONITOR_SOCKET_PATHFILE,server,nowait
            
            -spice $SPICE_PARAMS

            -device usb-host,vendorid=0x2357,productid=0x0109

        )

        # # add_qemu_usb_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_usb_args QEMU_ARGUMENTS
        # # add_qemu_input_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_input_args QEMU_ARGUMENTS
        # # add_qemu_storage_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_storage_args QEMU_ARGUMENTS
        # # add_qemu_controller_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_controller_args QEMU_ARGUMENTS
        # # add_qemu_graphic_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_graphic_args QEMU_ARGUMENTS
        # # add_qemu_network_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_network_args QEMU_ARGUMENTS
        # # add_qemu_audio_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_audio_args QEMU_ARGUMENTS
        # # add_qemu_hugepages_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_hugepages_args QEMU_ARGUMENTS
        local qemu_builders=(
            build_qemu_usb_args
            build_qemu_input_args
            build_qemu_storage_args
            build_qemu_controller_args
            build_qemu_graphic_args
            build_qemu_network_args
            build_qemu_audio_args
            build_qemu_hugepages_args
            build_qemu_share_args
            build_qemu_cpu-pinning_args
            build_qemu_swtpm_args
        )
        for builder in "${qemu_builders[@]}"; do
            add_qemu_args_by_builder "$builder" QEMU_ARGUMENTS
        done
        if [[ "$HUGEPAGES_ALLOCATION_SUCCESS" != "true" ]]; then
            QEMU_ARGUMENTS+=(
                -device virtio-balloon-pci,id=balloon0
            )
            log_debug "aggiunto virtio-balloon-pci"
        fi
        # # add_qemu_share_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_share_args QEMU_ARGUMENTS
        # # add_qemu_cpu-pinning_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_cpu-pinning_args QEMU_ARGUMENTS
        # # add_qemu_tpm_args QEMU_ARGUMENTS
        # add_qemu_args_by_builder build_qemu_swtpm_args QEMU_ARGUMENTS

        # Nome VM e boot
        # [ -n "$VM_NAME" ] && QEMU_ARGUMENTS+=( -name "$VM_NAME")
        [ "$QEMU_BOOT_MENU" = "true" ] && QEMU_ARGUMENTS+=( -boot menu=on)
        [ "$QEMU_DAEMONIZE" = "true" ] && QEMU_ARGUMENTS+=( -daemonize)
        [ "$QEMU_NODEFAULTS" = "true" ] && QEMU_ARGUMENTS+=( -nodefaults)
        [ "$QEMU_WINDOW" = "true" ] && QEMU_ARGUMENTS+=( -display gtk,gl=on,show-cursor=on)
        [ "$DISPLAY_SPICEAPP" = "true" ] && QEMU_ARGUMENTS+=( -display spice-app)
        [ "$QEMU_LOG_ENABLED" = "true" ] && QEMU_ARGUMENTS+=( -D $QEMU_LOG_PATHFILE -d guest_errors)

        log_debug "Preparazione argomenti QEMU completata" 
    }

    # add_qemu_storage_args() {
    #     local -n args_ref=$1
    #     local storage_args=()

    #     build_qemu_storage_arguments storage_args
    #     args_ref+=("${storage_args[@]}")
    # }

    # add_qemu_share_args() {
    #     local -n args_ref=$1
    #     local share_args=()

    #     build_qemu_share_args share_args
    #     args_ref+=("${share_args[@]}")
    # }

    # add_qemu_cpu-pinning_args() {
    #     local -n args_ref=$1
    #     local cpu-pinning_args=()

    #     build_qemu_cpu-pinning_args cpu-pinning_args
    #     args_ref+=("${cpu-pinning_args[@]}")
    # }

    # add_qemu_tpm_args() {
    #     local -n args_ref=$1
    #     local tpm_args=()
        
    #     build_qemu_swtpm_args tpm_args
    #     args_ref+=("${tpm_args[@]}")
    # }

    # add_qemu_controller_args() {
    #     local -n args_ref=$1
    #     local controller_args=()
        
    #     build_qemu_controller_args controller_args
    #     args_ref+=("${controller_args[@]}")
    # }

    # add_qemu_input_args() {
    #     local -n args_ref=$1
    #     local input_args=()

    #     build_qemu_input_args input_args
    #     args_ref+=("${input_args[@]}")
    # }

    # add_qemu_graphic_args() {
    #     local -n args_ref=$1
    #     local graphic_args=()

    #     build_qemu_graphic_args graphic_args
    #     args_ref+=("${graphic_args[@]}")
    # }

    # add_qemu_hugepages_args() {
    #     local -n args_ref=$1
    #     local hugepages_args=()

    #     build_qemu_hugepages_args hugepages_args
    #     args_ref+=("${hugepages_args[@]}")
    # }

    # add_qemu_usb_args() {
    #     local -n args_ref=$1
    #     local usb_args=()

    #     build_qemu_usb_args usb_args
    #     args_ref+=("${usb_args[@]}")
    # }

    # add_qemu_network_args() {
    #     local -n args_ref=$1
    #     local usb_args=()

    #     build_qemu_network_args usb_args
    #     args_ref+=("${usb_args[@]}")
    # }

    # add_qemu_audio_args() {
    #     local -n args_ref=$1
    #     local usb_args=()

    #     build_qemu_audio_args usb_args
    #     args_ref+=("${usb_args[@]}")
    # }
