#!/bin/bash
# File: launch.sh
# Descrizione: Script principale per avviare la VM. Carica tutti i moduli e gestisce il ciclo di vita.

set -euo pipefail
# set -Eeuo pipefail
# trap 'echo "[ERRORE] Linea $LINENO: comando fallito"; exit 1' ERR

# Defaults
config_file="windows.conf"
# Opzioni CLI
while getopts "c:" opt; do
  case $opt in
    c) config_file="$OPTARG";;
    *) echo "Uso: $0 [-c config_file]"; exit 1;;
  esac
done
# Carico prima la config specifica, poi i fallback
source "$config_file"
# source modules/fallback_config.sh

# source "$(dirname "$0")/windows.conf"

# MODULES_PATH="${BASH_SOURCE%/*}/modules"
MODULES_PATH="./modules"
source "${MODULES_PATH}/fallback_config.sh"
source "${MODULES_PATH}/logging.sh"

source "${MODULES_PATH}/hugepages.sh"
source "${MODULES_PATH}/enviroment.sh"
source "${MODULES_PATH}/host_info.sh"
source "${MODULES_PATH}/sw_support.sh"
source "${MODULES_PATH}/storage.sh"
source "${MODULES_PATH}/controller.sh"
source "${MODULES_PATH}/virtiofs.sh"
source "${MODULES_PATH}/pinning.sh"
source "${MODULES_PATH}/swtpm.sh"
source "${MODULES_PATH}/input.sh"
source "${MODULES_PATH}/graphic.sh"
source "${MODULES_PATH}/usb.sh"
source "${MODULES_PATH}/qemu_arguments.sh"

init_logging

case "$VM_PLATFORM" in
    WINDOWS | LINUX | MACOS) ;;
    *) die "OS $VM_PLATFORM non supportato" ;;
esac

trap 'cleanup_all; exit $?' EXIT
trap 'cleanup_all; exit 130' INT
trap 'cleanup_all; exit 143' TERM

# Rileva hardware prima di tutto
detect_host_info
show_host_info

# Verifica dipendenze e permessi
verify_sudo_privileges
verify_dependencies
verify_kernel_modules

# Verifica ambiente
check_environment

prepare_storage_arguments

# setup_hugepages metterlo sempre prima di setup_virtiofsd
setup_hugepages 

setup_virtiofsd
setup_swtpm

prepare_qemu_arguments

log_debug "Argomenti QEMU:"
formatted_args=$(format_args "${QEMU_ARGUMENTS[@]}")
log_debug "$formatted_args"

show_vm_info

log_operation "Avvio QEMU $([[ $REQUIRE_SUDO_FOR_QEMU == true ]] && echo 'con sudo')..."
$SUDO_CMD "$QEMU_BIN_PATHFILE" "${QEMU_ARGUMENTS[@]}"
exit_code=$?
if [[ $exit_code -eq 0 ]]; then
    log_success "=== VM SPENTA CON SUCCESSO ==="
else
    log_error "=== VM TERMINATA CON ERRORE [$exit_code] ==="
fi
exit $exit_code