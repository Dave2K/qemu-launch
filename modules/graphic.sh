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
            # if [[ "$VM_HAS_VIRTIO" == "true" ]]; then
            #     args_ref+=(
            #         -vga qxl
            #     )
            # else
            #     args_ref+=(
            #         -vga virtio
            #     )
            # fi
            args_ref+=(

                # -device qxl
                # -device qxl
                
                -vga qxl
                -global qxl-vga.ram_size=67108864
                -global qxl-vga.vram_size=67108864
                # -display vnc=:1    

                -device virtio-serial-pci
                -chardev spicevmc,id=spicechannel0,name=vdagent
                -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0
            )
            # args_ref+=(
            #     -vga virtio  # Usa virtio invece di qxl
            #     -device virtio-gpu-pci
            #     -device virtio-serial-pci
            #     -chardev spicevmc,id=spicechannel0,name=vdagent
            #     -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0
            # )
            ;;
        *)
            log_error "OS $VM_OS_TYPE non riconosciuto (grafica)"
            die
            ;;
    esac
}
