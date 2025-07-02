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
            # if [[ "$VM_HAS_GUESTTOOLS" == "true" ]]; then
            #     args_ref+=(
            #         -vga qxl
            #     )
            # else
            #     args_ref+=(
            #         -vga virtio
            #     )
            # fi
            # if [[ "$VM_HAS_GUESTTOOLS" == "true" ]]; then

                args_ref+=(
                    -vga qxl
                    -global qxl-vga.ram_size=67108864
                    -global qxl-vga.vram_size=67108864
                    # -device virtio-gpu-pci,max_outputs=1,virgl=on,xres=1920,yres=1080
                    # -display spice,gl=on
                )
            # else

                # args_ref+=(
                #     # -vga std
                #     -vga virtio
                #     -device virtio-gpu-pci
                #     -global virtio-gpu.ram_size=67108864
                #     -global virtio-gpu.vram_size=67108864     
                #     -display gtk 
                # )
            # fi
            args_ref+=(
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
