# File: modules/graphic.sh

build_qemu_graphic_args() {
    local -n args_ref=$1
    args_ref=()

    case "$VM_OS_TYPE" in
        MACOS)
            args_ref+=(
                -vga vmware
            )
            ;;
        WINDOWS)
            if [[ "${DISPLAY_SPICEAPP:-false}" == "true" ]]; then
                # 64 MiB di framebuffer QXL consentono risoluzioni oltre 2560x1600.
                # ram_size_mb deve essere almeno il doppio di vgamem_mb.
                args_ref+=( -device qxl-vga,vgamem_mb=64,ram_size_mb=128 )
            else
                args_ref+=( -vga std )
            fi
            ;;
        LINUX)
            if [[ "${DISPLAY_SPICEAPP:-false}" == "true" ]]; then
                # QXL + SPICE permettono all'agente guest di richiedere risoluzioni dinamiche.
                args_ref+=( -vga qxl )
            else
                args_ref+=( -vga std )
            fi
            ;;
        *)
            log_error "OS $VM_OS_TYPE non riconosciuto (grafica)"
            die
            ;;
    esac
}
