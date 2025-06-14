# File: modules/input.sh

build_qemu_input_args() {
    local -n args_ref=$1
    args_ref=()

    case "$VM_PLATFORM" in
        WINDOWS | LINUX)
            args_ref+=(
                -device qemu-xhci,id=xhci
                -device usb-tablet,bus=xhci.0
                -device usb-kbd,bus=xhci.0
                -spice agent-mouse=on
            )
            ;;
        MACOS)
            args_ref+=(
                -device ich9-usb-uhci1,id=uhci1
                -device ich9-usb-uhci2,id=uhci2
                -device ich9-usb-uhci3,id=uhci3
                -device ich9-usb-ehci1,id=ehci1
                -device usb-kbd,bus=uhci1.0
                -device usb-mouse,bus=uhci2.0
            )
            ;;
        *)
            die "OS $VM_PLATFORM non riconosciuto (input)"
            ;;
    esac
}