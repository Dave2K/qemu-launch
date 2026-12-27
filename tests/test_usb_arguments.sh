#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "${ROOT}/modules/device/usb.sh"

DEVICE_PARAM_CONTROLLERINDEX_NAME=controllerindex
DEVICE_PARAM_DRIVER_NAME=driver
DEVICE_PARAM_INTERFACE_NAME=interface
DEVICE_PARAM_HOSTBUS_NAME=hostbus
DEVICE_PARAM_HOSTADDR_NAME=hostaddr
DEVICE_PARAM_VENDORID_NAME=vendorid
DEVICE_PARAM_PRODUCTID_NAME=productid
DEVICE_PARAM_PORT_NAME=port
DEVICE_PARAM_BUS_NAME=bus

OPTIONAL_ARGS=""
QEMU_USB_CONTROLLER_ALREADY_ADDED["qemu-xhci_1"]=""
get_qemu_params() { printf '%s' "$OPTIONAL_ARGS"; }
get_device_id() { [[ "$1" == "2" ]] && printf '%s' "qemu-xhci_1"; }
get_device_param() {
    local index="$1" param="$2"
    case "$index:$param" in
        1:controllerindex|3:controllerindex|4:controllerindex) printf '2' ;;
        2:driver) printf 'qemu-xhci' ;;
        1:interface) printf 'usb-kbd' ;;
        3:interface) printf 'usb-tablet' ;;
        4:interface) printf 'usb-host' ;;
        *) printf '' ;;
    esac
}

args=()
qemu_usb_attach_device 1 args
[[ "${args[*]}" == "-device qemu-xhci,id=qemu-xhci_1 -device usb-kbd" ]] || {
    printf 'FAIL: argomenti tastiera inattesi: %s\n' "${args[*]}" >&2
    exit 1
}

args=()
qemu_usb_attach_device 3 args
[[ "${args[*]}" == "-device usb-tablet" ]] || {
    printf 'FAIL: argomenti tablet inattesi: %s\n' "${args[*]}" >&2
    exit 1
}

OPTIONAL_ARGS="hostbus=1,hostaddr=2"
args=()
qemu_usb_attach_device 4 args
[[ "${args[*]}" == "-device usb-host,hostbus=1,hostaddr=2" ]] || {
    printf 'FAIL: parametri USB opzionali inattesi: %s\n' "${args[*]}" >&2
    exit 1
}

printf '%s\n' "PASS: argomenti USB senza virgola finale e parametri opzionali preservati"
