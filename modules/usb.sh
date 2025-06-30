# File: modules/usb.sh

build_qemu_usb_args() {
    local -n args_ref=$1

    args_ref=()
    args_ref=(
        # usb wifi
        # -device usb-host,vendorid=0x2357,productid=0x0109,id=usbid_0x2357_0x0109,bus=$XHCI_QEMU_USB_ID.0
    )
}
