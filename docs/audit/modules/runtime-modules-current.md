# Mappa dei moduli runtime — baseline corrente

## Provenienza

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Branch: `fix/runtime-lifecycle-safety`
- Evidenza: analisi statica di `launch.sh` e dei moduli caricati.
- Stato: prima classificazione funzionale; non è ancora l'inventario completo di funzioni/globali/call graph.

## Ordine di caricamento dal launcher

`launch.sh` carica, nell'ordine:

1. `logging.sh` e `error_handling.sh` prima della configurazione, per bootstrap e trap.
2. File VM tramite `source`.
3. `fallback_config.sh` e `process_manager.sh`.
4. `hugepages.sh`, `misc.sh`, `host_info.sh`, `sw_support.sh`, `utils.sh`, `virtiofs.sh`, `cpu-pinning.sh`, `swtpm.sh`.
5. `graphic.sh`, `audio.sh`, `qemu_arguments.sh`, `vm_config.sh`, `vm_device.sh`.
6. I moduli in `modules/device/*.sh` vengono caricati dinamicamente da `load_device_modules()`, chiamata all'inizio di `build_vmdevices()`.

`input.sh` è presente nel repository ma la riga che lo carica è commentata; il suo builder non partecipa al flusso standard di `launch.sh`.

## Responsabilità osservate

| Modulo | Responsabilità statica | Stato di approfondimento |
|---|---|---|
| `logging.sh` | Logger su console/file, livelli e ripristino dei file descriptor. | Da verificare gestione errori I/O e semantica dei livelli. |
| `error_handling.sh` | Trap EXIT/ERR/INT/TERM/USR1, cleanup una sola volta e propagazione errori dalle subshell. | Prima lettura completata; restano test fault-injection. |
| `fallback_config.sh` | Default, normalizzazione OS, costanti, profili, parametri e mappa dei default device. | Prima lettura completata; `configuration.csv` contiene 59 record parziali, catalogo ancora da completare. |
| `process_manager.sh` | Identità QEMU, PID file, ricerca processi e client QMP. | Prima lettura completata; test mock presenti ma non eseguiti. |
| `hugepages.sh` | Prenotazione e rilascio HugePages con lock globale; builder memory backend. | Side effect host identificati; verifica dinamica bloccata a host controllato. |
| `misc.sh` | Verifiche ambiente/permessi, cleanup generale, conversioni memoria e riepiloghi. | Prima lettura parziale; inventario funzioni ancora da fare. |
| `host_info.sh` | Rilevamento CPU virtualization, cmdline kernel, IOMMU, moduli KVM/VFIO e OS. | I getter OS sono usati da `show_vm_info()`; sei predicate non hanno caller diretto trovato nei 49 file `.sh`/`.py` tracciati (OBS-027). |
| `sw_support.sh` | Controllo binari/pacchetti, sudo, caricamento moduli kernel e verifica client SPICE. | Side effect modprobe/sudo identificati. |
| `utils.sh` | Riparazione permessi KVM/workspace e conversioni/utility. | Da verificare chiamanti e uso effettivo. |
| `virtiofs.sh` | Cleanup/avvio virtiofsd, directory condivisa e builder QEMU. | Side effect e processo identificati; verifica runtime non eseguita. |
| `cpu-pinning.sh` | Generazione mappa auto da `lscpu` e builder `-vcpu`. | Algoritmo statico individuato; compatibilità QEMU non verificata. |
| `swtpm.sh` | Avvio/cleanup swtpm e builder TPM emulator. | Side effect e processo identificati; verifica runtime non eseguita. |
| `graphic.sh` | Argomenti VGA/display in base a guest e SPICE, con override configurabile. | Prima lettura completata. |
| `audio.sh` | Builder audio PulseAudio/PipeWire backend `pa` con device HDA. | Prima lettura completata; opzioni QEMU da verificare per versione. |
| `input.sh` | Builder tastiera/tablet USB per guest Windows/Linux e controller UHCI/EHCI per macOS. | File non caricato dal launcher standard. |
| `qemu_arguments.sh` | Argomenti base, QMP/monitor, clipboard, builder e opzioni extra. | Prima lettura completata; snapshot command line da produrre. |
| `vm_config.sh` | Parsing richieste device, validazione tipo/profilo/parametri e registro `VM_CONFIG`. | Prima lettura completata; limiti del parser da testare. |
| `vm_device.sh` | Caricamento builder device, registro `VM_DEVICES`, allocazione ID/controller e dispatch. | Prima lettura completata; grafo relazioni da produrre. |

## Builder dei dispositivi

| Modulo | Ruolo osservato |
|---|---|
| `device/drive.sh` | Trasferisce parametri storage e costruisce `-drive`. |
| `device/network.sh` | Genera MAC casuale quando richiesto, registra rete e compone user-netdev/device. |
| `device/nvme.sh` | Raggruppa drive in controller NVMe, assegna seriale e NSID, crea `nvme` e `nvme-ns`. |
| `device/sata.sh` | Raggruppa drive per controller AHCI e assegna porte SATA. |
| `device/scsi.sh` | Raggruppa drive su virtio-scsi, gestisce code e IOThread, crea scsi-hd. |
| `device/usb.sh` | Raggruppa periferiche USB per driver/controller e compone i device. |
| `device/virtioblk.sh` | Crea drive e device virtio-blk-pci, con code e IOThread opzionale. |

## Dipendenze e cautele

- I moduli Bash sono caricati nello stesso processo tramite `source`: condividono scope globale, funzioni, variabili e file descriptor.
- L'ordine di caricamento è rilevante: molti moduli presuppongono logger, costanti, array e funzioni definiti da moduli precedenti.
- I builder device vengono caricati da glob `modules/device/*.sh`; l'ordine lessicografico del glob non dovrebbe essere assunto come contratto senza verificare dipendenze reali.
- `build_vmdevices` costruisce prima gli oggetti interni; `build_qemu_device_args` genera poi gli argomenti QEMU. Non confondere l'indice interno del device con l'ID QEMU.
- `utils.sh` contiene una funzione `fix_kvm_perms` che esegue anche `chown -R` sul workspace: prima di descrivere il suo uso effettivo occorre individuare tutti i chiamanti. Non eseguirla durante l'audit.
- `sw_support.sh` può invocare `sudo modprobe`; non è una fase puramente read-only.
- Le procedure in `script_passtrough/` sono separate dai moduli runtime e non vengono caricate da `launch.sh`.

## Da completare

- Inventario funzione per funzione con intervalli di righe.
- Call graph e dipendenze effettive tra funzioni.
- Lettori/scrittori delle variabili globali.
- Inventario dei side effect e proprietario delle risorse.
- Confronto di ciascuna responsabilità con la documentazione storica.
- Esecuzione dei test in ambiente isolato e controllato.
