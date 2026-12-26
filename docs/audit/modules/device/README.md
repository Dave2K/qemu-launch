# Audit moduli device

Sorgenti: `modules/device/*.sh`.

## File

- `drive.sh`
- `network.sh`
- `nvme.sh`
- `sata.sh`
- `scsi.sh`
- `usb.sh`
- `virtioblk.sh`

## Attività

- [ ] Elencare ogni funzione di attach e ogni builder QEMU.
- [ ] Tracciare controller, bus, drive, namespace e device.
- [ ] Registrare gli algoritmi di generazione degli ID.
- [ ] Documentare ordine di creazione e dipendenze controller/device.
- [ ] Tracciare MAC, seriali, tag, path e identificatori.
- [ ] Registrare default e opzioni specifiche per tipo.
- [ ] Verificare combinazioni valide e non valide.
- [ ] Creare fixture per configurazioni singole e multiple.
- [ ] Confrontare gli argomenti generati con QEMU reale.

## Output

Catalogo dei device, grafo delle relazioni e snapshot di command line. Riferimenti: `architecture/devices/` e `architecture/qemu/`.
