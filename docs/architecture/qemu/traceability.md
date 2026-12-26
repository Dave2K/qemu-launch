# Tracciabilità — QEMU

> Baseline da verificare.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| QEMU-001 | `modules/qemu_arguments.sh` e builder device | tutte le opzioni, ordine, ripetizioni e quoting | `qemu/arguments/` | snapshot command line | UNVERIFIED |
| QEMU-002 | `launch.sh` | invocazione, foreground/daemon, PID, stdout/stderr | `qemu/process.py` | process fake + QEMU reale | UNVERIFIED |
| QEMU-003 | `tools_utils.sh` | socket monitor, HMP/QMP, query e comandi | `qemu/qmp.py`, `qemu/hmp.py` | server fake + QEMU reale | UNVERIFIED |
| QEMU-004 | `tools_utils.sh`, `tools.sh` | statistiche, info e parsing output | `qemu/monitoring.py` | fixture e query runtime | UNVERIFIED |

## Da tracciare

Registrare versione QEMU, opzioni condizionali, opzioni deprecate, dipendenze tra argomenti, endpoint monitor, comandi usati e parser testuali. Separare le query informative dalle azioni che cambiano lo stato della VM.
