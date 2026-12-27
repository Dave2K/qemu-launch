# Audit moduli Bash

Sorgenti: `modules/*.sh` alla baseline audit `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` sul branch `docs/python-migration-blueprint`.

## File da esaminare

`audio.sh`, `cpu-pinning.sh`, `error_handling.sh`, `fallback_config.sh`, `graphic.sh`, `host_info.sh`, `hugepages.sh`, `input.sh`, `logging.sh`, `misc.sh`, `qemu_arguments.sh`, `sw_support.sh`, `swtpm.sh`, `utils.sh`, `virtiofs.sh`, `vm_config.sh`, `vm_device.sh`.

## File aggiunti dopo la baseline

Il branch di manutenzione `fix/runtime-lifecycle-safety` contiene anche `modules/process_manager.sh`, assente dalla baseline audit. Non includerlo nell'inventario della baseline: un audit che comprenda questo modulo deve dichiarare una baseline aggiornata e distinguere i risultati aggiunti successivamente.

## Ricognizione corrente

- [Mappa delle responsabilità dei moduli runtime](runtime-modules-current.md): prima classificazione statica sul branch corrente; non sostituisce gli inventari funzione/globali.
- [Builder QEMU di supporto](qemu-support-builders-current.md): review statica di grafica, audio, HugePages, CPU pinning, VirtioFS, TPM e ordine di composizione degli argomenti.

## Attività

- [x] Prima ricognizione semantica dei builder di supporto e dei relativi effetti host (documento dedicato); inventario puntuale e call graph restano da completare.
- [ ] Inventariare funzioni e intervalli di righe.
- [ ] Identificare variabili globali definite, lette e scritte.
- [ ] Registrare funzioni richiamate in altri file.
- [ ] Individuare dipendenze dall'ordine di caricamento.
- [ ] Classificare funzioni pure, I/O, processi e mutazioni host.
- [ ] Documentare precondizioni, output, errori e status code.
- [ ] Rilevare duplicazioni e responsabilità sovrapposte.
- [ ] Collegare ogni comportamento a un requisito e a un test.

## Output

Usare i registri in `../inventories/` e i modelli in `../templates/`. Non effettuare ancora una traduzione file-per-file.

