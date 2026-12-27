# Tracciabilità — Configurazione

> Baseline da verificare. Lo schema TOML resta candidato.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| CFG-001 | `windows.conf`, `modules/fallback_config.sh`, `modules/vm_config.sh` | tutte le chiavi, default, tipi e validazioni | `config/schema.py`, `config/loader.py` | fixture completa per ogni chiave | UNVERIFIED |
| CFG-002 | `launch.sh` e parser/config helper | risoluzione del file, precedenza tra fonti e percorsi relativi/assoluti | `config/loader.py` | precedenza, percorso relativo/assoluto e file mancante | UNVERIFIED |
| CFG-003 | `modules/vm_config.sh`, `modules/vm_device.sh` | accessori config e struttura device | `config/models.py` | tipi, ID, valori limite | UNVERIFIED |
| CFG-004 | `windows.conf` | espansioni Bash e valori dinamici | `config/legacy_import.py` | import senza esecuzione del file | UNVERIFIED |

## Inventario obbligatorio

Per ogni chiave: nome originale, file, tipo Bash effettivo, default, obbligatorietà, valori ammessi, unità, espansioni, dipendenze, effetto QEMU/host e campo TOML target.

## Vincoli di sicurezza

Il file legacy non deve essere eseguito con `source` durante l'importazione. Qualsiasi espressione shell deve essere classificata come valore letterale, espansione supportata o elemento non convertibile da risolvere esplicitamente.
