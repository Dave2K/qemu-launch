# Audit configurazione

Sorgenti primarie: `ubuntu.conf`, `windows.conf`, `config/defaults.json`, `config/load_defaults.py`. Sorgenti correlate: `modules/fallback_config.sh`, `modules/vm_config.sh`, `modules/vm_device.sh`.

## Ricognizione corrente

- [Modello di configurazione runtime corrente](current-configuration-model.md): precedenza, default JSON/Bash, profili device e limiti del parser.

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
