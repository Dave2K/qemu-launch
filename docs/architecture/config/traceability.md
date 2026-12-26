# Tracciabilità — Configurazione

> Baseline da verificare. Lo schema TOML resta candidato.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| CFG-01 | `windows.conf`, `modules/fallback_config.sh`, `modules/vm_config.sh` | tutte le chiavi, default, tipi e validazioni | `config/schema.py`, `config/loader.py` | fixture completa per ogni chiave | UNVERIFIED |
| CFG-02 | `launch.sh` e parser/config helper | selezione file e priorità config | `config/loader.py` | precedenza e file mancante | UNVERIFIED |
| CFG-03 | `modules/vm_config.sh`, `modules/vm_device.sh` | accessori config e struttura device | `config/models.py` | tipi, ID, valori limite | UNVERIFIED |
| CFG-04 | `windows.conf` | espansioni Bash e valori dinamici | `config/legacy_import.py` | import senza esecuzione del file | UNVERIFIED |

## Inventario obbligatorio

Per ogni chiave: nome originale, file, tipo Bash effettivo, default, obbligatorietà, valori ammessi, unità, espansioni, dipendenze, effetto QEMU/host e campo TOML target.

## Vincoli di sicurezza

Il file legacy non deve essere eseguito con `source` durante l'importazione. Qualsiasi espressione shell deve essere classificata come valore letterale, espansione supportata o elemento non convertibile da risolvere esplicitamente.
