# Audit entrypoint

Sorgente primario: `launch.sh`.

## Obiettivo

Ricostruire in modo preciso il comportamento dell'applicazione dal processo iniziale fino all'avvio o alla terminazione di QEMU.

## Documenti

- [Scheda storica di launch.sh](../../../docs.old/audit/entrypoint/launch.sh.md): ricognizione basata sulla baseline storica `cbf56b4`; non descrive da sola il branch corrente.
- [Ricostruzione storica del lifecycle runtime](../../../docs.old/audit/entrypoint/runtime-lifecycle.md): analisi riferita a una baseline distinta (`9d5945a7e03b43dd9c862ec0ff6e8076b280722e`); conservarla come riferimento storico.
- [Lifecycle runtime corrente](runtime-lifecycle-current.md): analisi statica riferita alla baseline `2eed996` del branch `fix/runtime-lifecycle-safety`.

## Attività

- [ ] Identificare tutte le opzioni CLI, i default e gli errori d'uso.
- [ ] Tracciare risoluzione di `SCRIPT_PATH`, `MODULES_PATH` e file di configurazione.
- [ ] Elencare i file caricati con `source` nell'ordine esatto.
- [ ] Separare bootstrap minimo, configurazione, rilevamento host e preparazione VM.
- [ ] Documentare controlli KVM, PID file e verifica identità processo.
- [ ] Ricostruire la sequenza delle fasi temporizzate.
- [ ] Documentare preparazione HugePages, argomenti QEMU, VirtIOFS, TPM e permessi.
- [ ] Ricostruire invocazione QEMU, log e codici di uscita.
- [ ] Distinguere modalità daemon e foreground.
- [ ] Documentare watcher e proprietà del cleanup.
- [ ] Analizzare segnali e trap in ogni processo/subshell.
- [ ] Definire test per fallimento di ogni fase.

## Output

- Scheda di `launch.sh` e ricostruzione del lifecycle.
- `../inventories/functions.csv`: funzioni e chiamanti.
- `../inventories/globals.csv`: stato globale.
- `../inventories/side-effects.csv`: risorse e cleanup.
- matrice di parità aggiornata.
