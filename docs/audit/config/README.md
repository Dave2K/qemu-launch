# Audit configurazione

Sorgente principale: `windows.conf`. Sorgenti correlate: `modules/fallback_config.sh`, `modules/vm_config.sh`, `modules/vm_device.sh`.

## Attività

- [ ] Estrarre tutte le variabili e i valori impostati dal file.
- [ ] Individuare variabili opzionali e default applicati altrove.
- [ ] Registrare tipo effettivo, unità e valori ammessi.
- [ ] Individuare array, command substitution, espansioni e calcoli shell.
- [ ] Tracciare ogni parametro fino al consumer.
- [ ] Distinguere configurazione utente, default e valori runtime derivati.
- [ ] Definire validazione e messaggi per valori non validi.
- [ ] Specificare import legacy senza eseguire il file.

## Output

Catalogo completo in `../inventories/configuration.csv` e proposta schema in `architecture/config/`.
