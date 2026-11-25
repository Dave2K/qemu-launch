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
        WINDOWS | LINUX)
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
