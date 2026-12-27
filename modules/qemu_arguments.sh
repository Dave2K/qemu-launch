# File: modules/qemu_arguments.sh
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
    # Canale VirtIO-Serial per l'agente guest.
    # In modalità SPICE usa spicevmc (clipboard + configurazione dinamica del display).
    # In modalità GTK mantiene il backend QEMU vdagent già supportato.
    if [[ "${VM_CLIPBOARD_ENABLED:-false}" == "true" ]]; then
        qemu_arguments_ref+=( -device virtio-serial-pci,id=virtio-serial0 )
        if [[ "${DISPLAY_SPICEAPP:-false}" == "true" || "${DISPLAY_REMOTE_VIEWER:-false}" == "true" ]]; then
            qemu_arguments_ref+=(
                -chardev spicevmc,id=vdagent,name=vdagent
                -device virtserialport,chardev=vdagent,name=com.redhat.spice.0
            )
        else
            qemu_arguments_ref+=(
                -chardev qemu-vdagent,id=vdagent,name=vdagent,clipboard=on,mouse=off
                -device virtserialport,chardev=vdagent,name=com.redhat.spice.0
            )
        fi
    fi

    # abilito servizi di cominucazione QEMU
    qemu_arguments_ref+=(
        -qmp "unix:$QEMU_QMP_SOCKET_PATHFILE,server,nowait"
        -monitor "unix:$QEMU_MONITOR_SOCKET_PATHFILE,server,nowait"
    )

    # aggiungo il resto
    local qemu_builders=(
        build_qemu_device_args
        build_qemu_graphic_args
        build_qemu_audio_args
        build_qemu_hugepages_args
        build_qemu_share_args
        build_qemu_cpu-pinning_args
        build_qemu_swtpm_args
    )
    for builder in "${qemu_builders[@]}"; do
        add_qemu_args_by_builder "$builder" qemu_arguments_ref
    done

    # Server SPICE per client esterno Remote Viewer.
    if [[ "${DISPLAY_REMOTE_VIEWER:-false}" == "true" ]]; then
        qemu_arguments_ref+=( -spice "$SPICE_PARAMS" )
    fi

    # extra
    [ "$QEMU_BOOT_MENU_ENABLED" = "true" ] && qemu_arguments_ref+=( -boot menu=on,splash-time=10 )
    [ "$QEMU_DAEMONIZE" = "true" ] && qemu_arguments_ref+=( -daemonize)
    [ "$QEMU_NODEFAULTS" = "true" ] && qemu_arguments_ref+=( -nodefaults)
    if [[ "$QEMU_WINDOW" == "true" && "${DISPLAY_REMOTE_VIEWER:-false}" != "true" ]]; then
        if [[ "${DISPLAY_SPICEAPP:-false}" == "true" ]]; then
            qemu_arguments_ref+=( -display spice-app )
        else
            local display_options="gtk,show-cursor=on"
            [[ "${VM_CLIPBOARD_ENABLED:-false}" == "true" ]] && display_options="gtk,clipboard=on,show-cursor=on"
            qemu_arguments_ref+=( -display "$display_options" )
        fi
    fi
    # Parametri aggiuntivi definiti come stringa nel file .conf.
    if [[ -n "${VM_PARAMS_EXTRA//[[:space:]]/}" ]]; then
        local extra_args=()
        read -r -a extra_args <<< "$VM_PARAMS_EXTRA"
        qemu_arguments_ref+=( "${extra_args[@]}" )
        log_debug "Aggiunti ${#extra_args[@]} parametri QEMU extra"
    fi

    [ "$QEMU_LOG_ENABLED" = "true" ] && qemu_arguments_ref+=( -D "$QEMU_LOG_PATHFILE" -d guest_errors)

    log_success "Preparazione argomenti QEMU completata" 
}

# Costruisce gli argomenti QEMU per tutti i dispositivi
build_qemu_device_args() {
    local -n args_ref=$1
    args_ref=()

    log_debug "Costruzione argomenti QEMU"

    # Mappa per tracciare i controller creati
    local device_count=$(get_device_count)
    for ((index=1; index<=device_count; index++)); do
        local device_type=$(get_device_type "$index")
        local device_profile=$(get_device_profile "$index")
        
        log_debug "dispositivo #$index: type=$device_type, profile=$device_profile"

        # Instradamento alla funzione specifica
        case "$device_type" in
            $DEVICE_TYPE_OVMFCODE_NAME | \
            $DEVICE_TYPE_OVMFVARS_NAME | \
            $DEVICE_TYPE_IDECD_NAME | \
            $DEVICE_TYPE_IDEHD_NAME) 
                qemu_drive_attach_device "$index" args_ref ;;
            
            $DEVICE_TYPE_NVME_NAME) 
                qemu_nvme_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_VIRTIOBLK_NAME) 
                qemu_virtioblk_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_SCSI_NAME )
                qemu_scsi_attach_device "$index" args_ref ;;
            $DEVICE_TYPE_SATA_NAME )
                qemu_sata_attach_device "$index" args_ref ;;
            
            $DEVICE_TYPE_IOTHREAD_NAME | \
            $DEVICE_TYPE_CONTROLLER_NAME | \
            $DEVICE_TYPE_NAMESPACE_NAME) 
                log_trace "Disposito ignorato: $device_type"
                continue ;;
            
            $DEVICE_TYPE_NETWORK_NAME )
                qemu_network_attach_device "$index" args_ref ;;
            
            $DEVICE_TYPE_USBHOST_NAME | \
            $DEVICE_TYPE_USBTABLET_NAME | \
            $DEVICE_TYPE_USBKEYBOARD_NAME | \
            $DEVICE_TYPE_USBMOUSE_NAME )
                qemu_usb_attach_device "$index" args_ref ;;
            
             *) 
                log_error "Tipo dispositivo non supportato: $device_type"
                die ;;
        esac
        
        log_debug "  Dispositivo collegato: $(get_device_param "$index" "id")"
    done

    log_debug "Completata costruzione argomenti dispositivi"
}