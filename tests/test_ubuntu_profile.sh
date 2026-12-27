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

[[ "$windows_values" != "$ubuntu_values" ]] || {
    printf 'FAIL: Ubuntu non deve ereditare la topologia multi-device QXL di Windows\n' >&2
    exit 1
}

grep -Fq 'VM_GRAPHIC_DEVICES="-device qxl-vga,vgamem_mb=64,ram_size_mb=128,max_outputs=2,xres=800,yres=600"' "$ROOT/ubuntu.conf"
! grep -Fq -- '-device qxl,' "$ROOT/ubuntu.conf"
grep -Fq -- '-device qxl,' "$ROOT/windows.conf"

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

printf '%s\n' "PASS: profilo Ubuntu espone esattamente due output QXL su un solo device; Windows mantiene il device QXL secondario"
printf '%s\n' "PASS: profilo Ubuntu conserva SPICE, Remote Viewer, clipboard, q35, disco VirtIO e CD-ROM ISO"
