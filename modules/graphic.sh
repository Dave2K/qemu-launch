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
            args_ref+=(
                -vga qxl
                -global qxl-vga.ram_size=67108864
                -global qxl-vga.vram_size=67108864
            )

            # args_ref+=(
            #     # -device virtio-vga-gl
            #     # -display gtk,gl=on,show-cursor=on

            #     -device virtio-vga,virgl=off,rombar=0
            #     -device qxl-vga
            # )

            args_ref+=(
                -device virtio-serial-pci
                -chardev spicevmc,id=spicechannel0,name=vdagent
                -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0
            )
            ;;
        *)
            log_error "OS $VM_OS_TYPE non riconosciuto (grafica)"
            die
            ;;
    esac
}
