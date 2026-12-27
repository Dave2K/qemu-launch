# Audit configurazione

Sorgenti primarie: `ubuntu.conf`, `windows.conf`, `config/defaults.json`, `config/load_defaults.py`. Sorgenti correlate: `modules/fallback_config.sh`, `modules/vm_config.sh`, `modules/vm_device.sh`.

## Ricognizione corrente

- [Modello di configurazione runtime corrente](current-configuration-model.md): precedenza, default JSON/Bash, profili device e limiti del parser.
- `../inventories/configuration.csv`: 59 record statici (16 campi JSON, 33 fallback Bash, 8 campi specifici dei profili e 2 array device di profilo).
- Nessun file `.conf` è stato eseguito e nessun test di configurazione è stato lanciato. I record non costituiscono ancora un catalogo completo né una validazione runtime.

## Attività

- [ ] Estrarre tutte le variabili e i valori impostati dal file.
- [ ] Individuare variabili opzionali e default applicati altrove.
- [ ] Registrare tipo effettivo, unità e valori ammessi.
- [ ] Individuare array, command substitution, espansioni e calcoli shell.
- [ ] Tracciare ogni parametro fino al consumer.
- [ ] Distinguere configurazione utente, default e valori runtime derivati.
- [ ] Definire validazione e messaggi per valori non validi.
- [ ] Specificare import legacy senza eseguire il file.

## Stato e output

Il CSV è una prima tranche: restano da completare gli override di tutti i campi condivisi, i path derivati, le chiavi effettivamente consumate, i tipi/range, le condizioni di fallback e i parametri device supportati ma non usati dai profili attuali. Ogni riga deve essere ricondotta al consumer e a un test o restare `UNVERIFIED`.

Output previsto: catalogo completo in `../inventories/configuration.csv` e proposta schema in `architecture/config/`. La specifica TOML resta PROPOSED; non è implementazione corrente.
