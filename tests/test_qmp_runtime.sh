#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "${ROOT}/modules/process_manager.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "PASS: $*"; }

tmp="$(mktemp -d)"
trap 'if [[ -n "${server_pid:-}" ]]; then kill "$server_pid" 2>/dev/null || true; wait "$server_pid" 2>/dev/null || true; fi; rm -rf "$tmp"' EXIT
QEMU_QMP_SOCKET_PATHFILE="$tmp/qmp.sock"
SUDO_CMD=""

python3 - "$QEMU_QMP_SOCKET_PATHFILE" "$tmp/quit-seen" <<'PY' &
import json
import socket
import sys

path, marker = sys.argv[1:]
server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
server.bind(path)
server.listen(2)

for connection_index in range(2):
    connection, _ = server.accept()
    with connection:
        stream = connection.makefile("rwb")
        stream.write(b'{"QMP":{"version":{},"capabilities":[]}}\\r\\n')
        stream.flush()
        command = json.loads(stream.readline())
        if command.get("execute") != "qmp_capabilities":
            raise SystemExit("qmp_capabilities atteso")
        stream.write(b'{"return":{}}\\r\\n')
        stream.flush()

        command = json.loads(stream.readline())
        if connection_index == 0:
            if command.get("execute") != "query-status":
                raise SystemExit("query-status atteso")
            stream.write(b'{"return":{"status":"shutdown","running":false}}\\r\\n')
            stream.flush()
        else:
            if command.get("execute") != "quit":
                raise SystemExit("quit atteso")
            with open(marker, "w", encoding="utf-8") as output:
                output.write("quit")
server.close()
PY
server_pid=$!

for _ in {1..50}; do
    [[ -S "$QEMU_QMP_SOCKET_PATHFILE" ]] && break
    sleep 0.02
done
[[ -S "$QEMU_QMP_SOCKET_PATHFILE" ]] || fail "server QMP mock non avviato"

status="$(qemu_query_status)" || fail "query-status QMP fallita"
[[ "$status" == "shutdown" ]] || fail "stato QMP inatteso: $status"
pass "query-status rileva il guest spento"

qemu_request_quit || fail "comando QMP quit fallito"
wait "$server_pid" || fail "server QMP mock terminato con errore"
server_pid=""
[[ -f "$tmp/quit-seen" ]] || fail "il server non ha ricevuto QMP quit"
pass "quit QMP inviato dopo la verifica dello stato"

echo "Test QMP runtime completato."
