#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$ROOT/modules/device/drive.sh"

DEVICE_PARAM_ID_NAME=id
DEVICE_PARAM_FILE_NAME=file
DEVICE_PARAM_FORMAT_NAME=format
DEVICE_PARAM_CACHE_NAME=cache
DEVICE_PARAM_READONLY_NAME=readonly
DEVICE_PARAM_MEDIA_NAME=media
DEVICE_PARAM_DISCARD_NAME=discard
DEVICE_PARAM_AIO_NAME=aio
DEVICE_PARAM_DETECTZEROS_NAME=detect-zeroes
DEVICE_PARAM_INTERFACE_NAME=interface
DEVICE_PARAM_BUS_NAME=bus
DEVICE_TYPE_IDECD_NAME=ide-cd
DEVICE_TYPE_IDEHD_NAME=ide-hd
VM_MACHINE_FEATURES="type=q35,accel=kvm"

get_device_type() { printf '%s' "$MOCK_TYPE"; }
get_device_id() { printf '%s' "$MOCK_ID"; }
get_device_param() {
    case "$2" in
        "$DEVICE_PARAM_BUS_NAME") printf '%s' "${MOCK_BUS:-}" ;;
        *) printf '' ;;
    esac
}
get_qemu_params() { printf '%s' "$MOCK_DRIVE_PARAMS"; }

MOCK_TYPE=ide-cd
MOCK_ID=ide-cd_1
MOCK_DRIVE_PARAMS="file=/tmp/ubuntu.iso,format=raw,cache=none,readonly=on"
args=()
qemu_drive_attach_device 1 args
expected=(
    -drive "file=/tmp/ubuntu.iso,format=raw,cache=none,readonly=on,if=none,id=ide-cd_1"
    -device "ide-cd,bus=ide.1,drive=ide-cd_1,id=ide-cd_1"
)
[[ "${args[*]}" == "${expected[*]}" ]] || {
    printf 'FAIL: argomenti CD-ROM Q35 inattesi:\n%s\n' "${args[*]}" >&2
    exit 1
}
[[ "${args[*]}" != *"if=ide"* ]] || {
    printf '%s\n' "FAIL: backend CD-ROM Q35 usa ancora if=ide" >&2
    exit 1
}

MOCK_TYPE=ide-hd
MOCK_ID=ide-hd_1
MOCK_DRIVE_PARAMS="file=/tmp/disk.qcow2,format=qcow2"
args=()
qemu_drive_attach_device 1 args
[[ "${args[*]}" == *"-device ide-hd,bus=ide.0,drive=ide-hd_1,id=ide-hd_1"* ]] || {
    printf 'FAIL: argomenti disco Q35 inattesi:\n%s\n' "${args[*]}" >&2
    exit 1
}

VM_MACHINE_FEATURES="type=pc,accel=kvm"
MOCK_TYPE=ide-cd
MOCK_ID=ide-cd_1
MOCK_DRIVE_PARAMS="file=/tmp/legacy.iso,format=raw,if=ide"
args=()
qemu_drive_attach_device 1 args
[[ "${args[*]}" == *"file=/tmp/legacy.iso,format=raw,if=ide"* ]] || {
    printf 'FAIL: comportamento legacy non preservato: %s\n' "${args[*]}" >&2
    exit 1
}

printf '%s\n' "PASS: builder Q35 usa backend if=none e frontend IDE esplicito"

# Smoke test con QEMU reale: verifica che il bus ide.1 del controller AHCI
# integrato accetti il dispositivo CD-ROM generato dal builder.
if command -v qemu-system-x86_64 >/dev/null 2>&1 && command -v timeout >/dev/null 2>&1; then
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' EXIT
    truncate -s 1M "$tmpdir/empty.iso"
    set +e
    timeout 2 qemu-system-x86_64 \
        -machine q35,accel=tcg -m 256 -nodefaults -display none -S \
        -drive "file=$tmpdir/empty.iso,format=raw,if=none,id=cd0" \
        -device ide-cd,bus=ide.1,drive=cd0,id=cd0dev \
        -monitor none -serial none >"$tmpdir/qemu.log" 2>&1
    status=$?
    set -e
    if [[ "$status" -ne 124 ]]; then
        cat "$tmpdir/qemu.log" >&2
        printf 'FAIL: QEMU Q35/CD-ROM smoke test terminato con status %s (atteso timeout 124)\n' "$status" >&2
        exit 1
    fi
    printf '%s\n' "PASS: QEMU reale accetta CD-ROM sul bus SATA ide.1 (TCG)"
else
    printf '%s\n' "SKIP: QEMU reale non installato; eseguiti i test del builder"
fi
