# Audit moduli Bash

Sorgenti: `modules/*.sh`.

## File da esaminare

`audio.sh`, `cpu-pinning.sh`, `error_handling.sh`, `fallback_config.sh`, `graphic.sh`, `host_info.sh`, `hugepages.sh`, `input.sh`, `logging.sh`, `misc.sh`, `process_manager.sh`, `qemu_arguments.sh`, `sw_support.sh`, `swtpm.sh`, `utils.sh`, `virtiofs.sh`, `vm_config.sh`, `vm_device.sh`.

## Attività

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
