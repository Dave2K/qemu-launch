# File: modules/graphic.sh

build_qemu_graphic_args() {
    local -n args_ref=$1
    args_ref=()

    case "$VM_PLATFORM" in
        MACOS)
            args_ref+=(
                -vga vmware
            )
            ;;
        WINDOWS | LINUX)
            # if [[ "$VIRTIO_INSTALLED" == "false" ]]; then
            #     args_ref+=(
            #         -vga qxl
            #     )
            # else
            #     args_ref+=(
            #         -vga virtio
            #         -device virtio-serial-pci
            #         -chardev spicevmc,id=spicechannel0,name=vdagent
            #         -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0
            #     )
            # fi
            args_ref+=(
                -vga qxl
                -device virtio-serial-pci
                -chardev spicevmc,id=spicechannel0,name=vdagent
                -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0
            )
            ;;
        *)
            die "OS $VM_PLATFORM non riconosciuto (grafica)"
            ;;
    esac
}
