#!/usr/bin/env python3
"""Validate config/defaults.json and emit safe Bash assignments."""
import json
import shlex
import sys
from pathlib import Path

DEFAULTS_PATH = Path(__file__).with_name("defaults.json")
SCHEMA = {
    "logging": {
        "enabled": ("LOG_ENABLED", bool),
    },
    "qemu": {
        "daemonize": ("QEMU_DAEMONIZE", bool),
        "require_sudo": ("QEMU_REQUIRE_SUDO", bool),
        "log_enabled": ("QEMU_LOG_ENABLED", bool),
        "binary": ("QEMU_BIN_PATHFILE", str),
    },
    "runtime": {
        "temp_directory": ("WORKSPACE_TEMP_PATH", str),
        "pid_file_suffix": ("QEMU_PID_FILE_SUFFIX", str),
        "qmp_socket_suffix": ("QEMU_QMP_SOCKET_SUFFIX", str),
        "monitor_socket_suffix": ("QEMU_MONITOR_SOCKET_SUFFIX", str),
        "swtpm_pid_suffix": ("SWTPM_PID_SUFFIX", str),
        "swtpm_socket_suffix": ("SWTPM_SOCKET_SUFFIX", str),
        "virtiofs_socket_suffix": ("VIRTIOFSD_SOCKET_SUFFIX", str),
    },
    "timeouts": {
        "startup": ("QEMU_STARTUP_TIMEOUT", int),
        "shutdown": ("QEMU_SHUTDOWN_TIMEOUT", int),
        "auxiliary_process": ("AUXILIARY_PROCESS_TIMEOUT", int),
    },
}

def main():
    try:
        data = json.loads(DEFAULTS_PATH.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.get("config_version") != 1:
            raise ValueError("config_version mancante o non supportata")
        unknown_sections = set(data) - {"config_version", *SCHEMA.keys()}
        if unknown_sections:
            raise ValueError(f"sezioni non riconosciute: {', '.join(sorted(unknown_sections))}")
        for section, values in data.items():
            if section == "config_version":
                continue
            if not isinstance(values, dict):
                raise ValueError(f"la sezione {section} deve essere un oggetto")
            unknown = set(values) - set(SCHEMA[section])
            if unknown:
                raise ValueError(f"chiavi non riconosciute in {section}: {', '.join(sorted(unknown))}")
            for key, value in values.items():
                variable, expected = SCHEMA[section][key]
                if type(value) is not expected:
                    raise ValueError(f"{section}.{key}: tipo non valido")
                if expected is str and not value:
                    raise ValueError(f"{section}.{key}: valore vuoto")
                if expected is int and value <= 0:
                    raise ValueError(f"{section}.{key}: deve essere maggiore di zero")
                rendered = ("true" if value else "false") if expected is bool else str(value)
                print(f"{variable}={shlex.quote(rendered)}")
    except (OSError, json.JSONDecodeError, ValueError) as exc:
        print(f"Errore defaults.json: {exc}", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
