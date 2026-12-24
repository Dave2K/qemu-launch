#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

source "$ROOT_DIR/modules/misc.sh"

log_operation() { :; }
log_debug() { :; }
log_info() { :; }
log_warn() { :; }
log_error() { :; }
log_success() { :; }

KVM_DEVICE_PATH="$TMP_DIR/kvm"
HUGEPAGES_PATH="$TMP_DIR/hugepages"
CPUINFO_PATH="$TMP_DIR/cpuinfo"
CALL_LOG="$TMP_DIR/sudo.log"
: > "$KVM_DEVICE_PATH"
printf 'flags : fpu vmx sse\n' > "$CPUINFO_PATH"
: > "$CALL_LOG"
HUGEPAGES_ENABLED=false
MOCK_GROUPS="users kvm"
MOCK_SUDO_FAIL=""

id() {
    case "${1:-}" in
        -un) printf '%s\n' testuser ;;
        -nG) printf '%s\n' "$MOCK_GROUPS" ;;
        *) return 2 ;;
    esac
}

sudo() {
    printf '%s\n' "$*" >> "$CALL_LOG"
    case "${MOCK_SUDO_FAIL:-}:${1:-}" in
        chmod:chmod|chown:chown|mkdir:mkdir) return 1 ;;
    esac
    case "${1:-}" in
        mkdir|chmod) command "$@" ;;
        chown|usermod) return 0 ;;
        *) return 2 ;;
    esac
}

# Gruppo kvm assente: usermod viene eseguito una sola volta e serve un nuovo login.
MOCK_GROUPS="users"
if printf 's' | check_environment >/dev/null 2>&1; then
    echo "FAIL: gruppo kvm assente accettato"
    exit 1
fi
if [[ "$(wc -l < "$CALL_LOG")" -ne 1 ]] ||
   [[ "$(cat "$CALL_LOG")" != "usermod -aG kvm testuser" ]]; then
    echo "FAIL: gestione aggiunta gruppo kvm"
    exit 1
fi
echo "PASS: aggiunta gruppo kvm senza ricorsione"

# Ambiente valido: nessuna riparazione richiesta.
: > "$CALL_LOG"
MOCK_GROUPS="users kvm"
if ! check_environment >/dev/null 2>&1; then
    echo "FAIL: ambiente valido rifiutato"
    exit 1
fi
echo "PASS: verifica ambiente valido"

# HugePages assente: creazione e verifica dei permessi.
HUGEPAGES_ENABLED=true
if ! printf 's' | check_environment >/dev/null 2>&1; then
    echo "FAIL: riparazione directory HugePages"
    exit 1
fi
if [[ ! -d "$HUGEPAGES_PATH" || ! -w "$HUGEPAGES_PATH" ]]; then
    echo "FAIL: directory HugePages non pronta"
    exit 1
fi
echo "PASS: creazione e verifica directory HugePages"

# Un errore chmod deve essere propagato dalla riparazione automatica.
HUGEPAGES_ENABLED=false
MOCK_SUDO_FAIL="chmod"
if fix_environment_perms >/dev/null 2>&1; then
    echo "FAIL: errore chmod non propagato"
    exit 1
fi
echo "PASS: errore permessi propagato"

echo "Test environment checks completato."
