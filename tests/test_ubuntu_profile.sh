#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"

# I profili sono file dichiarativi: vengono caricati in shell isolate per
# evitare che le variabili di uno contaminino l'altro.
windows_values="$(bash -c '
    source "$1/windows.conf"
    printf "%s\n%s\n%s\n%s\n%s\n" \
        "$QEMU_WINDOW" "$DISPLAY_REMOTE_VIEWER" "$DISPLAY_SPICEAPP" \
        "$VM_CLIPBOARD_ENABLED" "$VM_GRAPHIC_DEVICES"
' _ "$ROOT")"

ubuntu_values="$(bash -c '
    source "$1/ubuntu.conf"
    printf "%s\n%s\n%s\n%s\n%s\n" \
        "$QEMU_WINDOW" "$DISPLAY_REMOTE_VIEWER" "$DISPLAY_SPICEAPP" \
        "$VM_CLIPBOARD_ENABLED" "$VM_GRAPHIC_DEVICES"
' _ "$ROOT")"

[[ "$windows_values" == "$ubuntu_values" ]] || {
    printf 'FAIL: configurazione grafica/SPICE Ubuntu diversa da Windows\nWindows:\n%sUbuntu:\n%s' \
        "$windows_values" "$ubuntu_values" >&2
    exit 1
}

bash -c '
    source "$1/ubuntu.conf"
    [[ "$VM_OS_TYPE" == "LINUX" ]]
    [[ "$QEMU_NODEFAULTS" == "true" ]]
    [[ "$VM_MACHINE_FEATURES" == *"type=q35"* ]]
    [[ "$SPICE_PARAMS" == *"unix=on,addr=$SPICE_SOCKET_PATHFILE"* ]]
    [[ "$SPICE_SOCKET_PATHFILE" == *"/qemu-launch/VM-Ubuntu/spice.sock" ]]
    [[ "$STORAGE_ISOFILES_PATH" == "/home/davide/Scaricati/ISO" ]]
    printf "%s\n" "${VM_DEVICE_REQUESTED[@]}" | grep -Fq "type=ide-cd file=$STORAGE_ISOFILES_PATH/ubuntu-26.04.1-desktop-amd64.iso"
    printf "%s\n" "${VM_DEVICE_REQUESTED[@]}" | grep -Fq "type=virtio-blk"
' _ "$ROOT"

printf '%s\n' "PASS: profilo Ubuntu allineato a Windows per QXL, SPICE, Remote Viewer, clipboard e finestra"
printf '%s\n' "PASS: profilo Ubuntu conserva q35, disco VirtIO e CD-ROM ISO"
