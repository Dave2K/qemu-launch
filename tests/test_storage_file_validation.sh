#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$ROOT/modules/vm_device.sh"

VM_CONFIG_CHAR_SEPARATOR=":"
VM_CONFIG_FAMILY_KEY="device"
DEVICE_PARAM_TYPE_NAME="type"
DEVICE_PARAM_FILE_NAME="file"
DEVICE_TYPE_IDECD_NAME="ide-cd"
DEVICE_TYPE_IDEHD_NAME="ide-hd"
DEVICE_TYPE_NVME_NAME="nvme"
DEVICE_TYPE_SCSI_NAME="scsi"
DEVICE_TYPE_SATA_NAME="sata"
DEVICE_TYPE_VIRTIOBLK_NAME="virtio-blk"
declare -A VM_DEVICES=()

log_error() { printf 'ERROR: %s\n' "$*" >&2; }
log_info() { :; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
: > "$tmp/disk.qcow2"
: > "$tmp/installer.iso"

VM_DEVICES["01:device:type"]="$DEVICE_TYPE_VIRTIOBLK_NAME"
VM_DEVICES["01:device:file"]="$tmp/disk.qcow2"
VM_DEVICES["02:device:type"]="$DEVICE_TYPE_IDECD_NAME"
VM_DEVICES["02:device:file"]="$tmp/installer.iso"

validate_device_files

VM_DEVICES["02:device:file"]="$tmp/missing.iso"
if validate_device_files 2>"$tmp/errors"; then
    printf '%s\n' "FAIL: file ISO inesistente accettato" >&2
    exit 1
fi
grep -Fq "$tmp/missing.iso" "$tmp/errors"
grep -Fq "QEMU non verrà avviato" "$tmp/errors"

printf '%s\n' "PASS: file disco e ISO esistenti accettati"
printf '%s\n' "PASS: file mancante segnalato prima dell'avvio QEMU"
