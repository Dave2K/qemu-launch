#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

source "$ROOT_DIR/modules/misc.sh"

log_operation() { :; }
log_error() { :; }
log_warn() { :; }
log_success() { printf '%s\n' "$*"; }
get_device_count() { printf '0\n'; }

KVM_DEVICE_PATH="$TMP_DIR/kvm-device"
SUDO_FAIL=false

sudo() {
    if [[ "$SUDO_FAIL" == true ]]; then
        return 1
    fi
    case "${1:-}" in
        chown)
            : > "${3:?}"
            ;;
        chmod)
            [[ -e "${3:?}" ]]
            ;;
        *)
            return 2
            ;;
    esac
}

# Riparazione KVM riuscita: il dispositivo simulato viene creato dal mock.
if ! printf 's' | fix_permissions >/dev/null 2>&1; then
    echo "FAIL: riparazione KVM valida segnalata come errore"
    exit 1
fi
if [[ ! -e "$KVM_DEVICE_PATH" ]]; then
    echo "FAIL: mock riparazione KVM non ha creato il dispositivo"
    exit 1
fi
echo "PASS: riparazione KVM completata"

# Un errore sudo deve essere propagato e non deve produrre un falso successo.
rm -f "$KVM_DEVICE_PATH"
SUDO_FAIL=true
if printf 's' | fix_permissions >/dev/null 2>&1; then
    echo "FAIL: errore sudo non propagato"
    exit 1
fi
echo "PASS: errore riparazione KVM propagato"

# Se l'utente rifiuta la correzione, la funzione mantiene il comportamento non bloccante.
SUDO_FAIL=false
if ! printf 'n' | fix_permissions >/dev/null 2>&1; then
    echo "FAIL: rifiuto correzione deve restare non bloccante"
    exit 1
fi
echo "PASS: rifiuto correzione non bloccante"

echo "Test fix_permissions completato."
