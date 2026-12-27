#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
EXPECTED_GRAPHICS="-device qxl-vga,vgamem_mb=64,ram_size_mb=128 -device qxl,vgamem_mb=64,ram_size_mb=128"

# Entrambi i profili devono dichiarare la stessa topologia QXL a due device.
for profile in ubuntu.conf windows.conf; do
    bash -c '
        source "$1/$2"
        [[ "$VM_GRAPHIC_DEVICES" == "$3" ]]
        [[ "$VM_GRAPHIC_DEVICES" != *"max_outputs="* ]]
        [[ "$VM_GRAPHIC_DEVICES" != *"xres="* ]]
        [[ "$VM_GRAPHIC_DEVICES" != *"yres="* ]]
        [[ "$QEMU_WINDOW" == "true" ]]
        [[ "$DISPLAY_REMOTE_VIEWER" == "true" ]]
        [[ "$DISPLAY_SPICEAPP" == "false" ]]
        [[ "$VM_CLIPBOARD_ENABLED" == "true" ]]
    ' _ "$ROOT" "$profile" "$EXPECTED_GRAPHICS"
done

bash -c '
    source "$1/ubuntu.conf"
    [[ "$VM_OS_TYPE" == "LINUX" ]]
    [[ "$QEMU_NODEFAULTS" == "true" ]]
    [[ "$VM_MACHINE_FEATURES" == *"type=q35"* ]]
    [[ "$SPICE_PARAMS" == *"unix=on,addr=$SPICE_SOCKET_PATHFILE"* ]]
    [[ "$SPICE_SOCKET_PATHFILE" == *"/qemu-launch/VM-Windows/spice.sock" ]]
    [[ "$STORAGE_ISOFILES_PATH" == "/home/davide/Scaricati/ISO" ]]
    printf "%s\\n" "${VM_DEVICE_REQUESTED[@]}" | grep -Fq "type=ide-cd file=$STORAGE_ISOFILES_PATH/ubuntu-26.04.1-desktop-amd64.iso"
    printf "%s\\n" "${VM_DEVICE_REQUESTED[@]}" | grep -Fq "type=virtio-blk"
' _ "$ROOT"

printf '%s\\n' "PASS: Ubuntu e Windows configurano entrambi due device QXL senza risoluzioni o output fissati"
printf '%s\\n' "PASS: profilo Ubuntu conserva SPICE, Remote Viewer, clipboard, q35, disco VirtIO e CD-ROM ISO"
