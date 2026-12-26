# Tracciabilità — Interfacce

> Baseline da verificare. CLI/TUI prima della GUI è una direzione di progetto già indicata.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| IF-01 | `tools.sh` | menu, azioni, navigazione e conferme | `interfaces/cli.py`, `interfaces/tui/` | test flussi e input | UNVERIFIED |
| IF-02 | `tools.sh`, `tools_utils.sh` | menu USB e chiamate monitor | `interfaces/tui/`, caso d'uso USB | attach/detach | UNVERIFIED |
| IF-03 | `tools_utils.sh` | informazioni VM e formattazione | `interfaces/presenters/` | fixture output | UNVERIFIED |
| IF-04 | script/task esistenti e launcher | prompt, pause, output essenziale/verboso | `interfaces/output.py` | TTY e non-TTY | UNVERIFIED |

## Vincoli

Nessuna logica di lifecycle o costruzione QEMU deve rimanere nel menu. I comandi CLI devono essere utilizzabili da script senza prompt bloccanti. Le conferme distruttive e la cancellazione dei dischi devono essere esplicite.
