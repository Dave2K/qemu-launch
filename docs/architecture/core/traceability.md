# Tracciabilità — Core

> Baseline da verificare. Nessuna funzione è dichiarata completamente tracciata.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| CORE-001 | `launch.sh` | parsing CLI, opzione `-c` e passaggio del percorso al loader | `core/bootstrap.py` | opzione presente/assente e argomenti non validi | UNVERIFIED |
| CORE-002 | `modules/fallback_config.sh`, `modules/vm_config.sh` | variabili globali, default, fallback | `config/defaults.py`, modello VM | fixture per profilo | UNVERIFIED |
| CORE-003 | `modules/error_handling.sh`, `launch.sh` | trap, exit, percorsi errore | `core/errors.py`, orchestrator | fault injection per fase | UNVERIFIED |
| CORE-004 | `modules/logging.sh` | funzioni, livelli, output, file log | `core/logging.py` | livelli essenziale/verboso | UNVERIFIED |
| CORE-005 | `launch.sh` | sequenza start/stop/cleanup | `core/lifecycle.py` | avvio, stop, reboot, viewer close | UNVERIFIED |
| CORE-006 | `launch.sh`, `modules/utils.sh` | lock, PID, socket, process detection | `core/process.py`, `core/locking.py` | doppio avvio e PID stale | UNVERIFIED |

## Da tracciare durante l'audit

- Tutte le funzioni definite e richiamate, con linee/commit.
- Variabili globali lette e modificate da ciascuna funzione.
- Ordine esatto delle fasi e dipendenze.
- Ogni trap e relativo cleanup.
- Segnali, timeout, modalità foreground/daemon.
- File, directory, socket e PID creati o rimossi.

## Regola

Non tradurre una funzione alla volta se questa nasconde effetti collaterali condivisi. Prima modellare il lifecycle e la proprietà delle risorse; poi implementare e testare.
