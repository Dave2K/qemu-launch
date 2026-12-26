# Modello di costruzione dei dispositivi QEMU — baseline corrente

## Provenienza e stato

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Evidenza: analisi statica di `modules/vm_config.sh`, `modules/vm_device.sh`, `modules/qemu_arguments.sh` e `modules/device/*.sh`.
- Nessun argomento è stato confrontato con un eseguibile QEMU reale; compatibilità e accettazione delle opzioni restano da verificare.

## 1. Pipeline interna

1. Il file VM definisce `VM_DEVICE_REQUESTED`, un array di richieste testuali.
2. `build_vmconfig()` passa ogni richiesta a `parse_and_register_config()`.
3. Il parser divide la stringa per spazi, legge `type`, `profile` e coppie `key=value`, valida i nomi e registra `VM_CONFIG`.
4. Vengono applicati prima i default del profilo `default`, poi quelli del profilo richiesto, infine i parametri espliciti.
5. `build_vmdevices()` carica dinamicamente tutti i file `modules/device/*.sh`, quindi trasforma ogni elemento di `VM_CONFIG` in un elemento di `VM_DEVICES`.
6. I builder di device allocano controller, namespace e IOThread quando richiesto e memorizzano gli indici interni.
7. `prepare_qemu_arguments()` richiama `build_qemu_device_args()`, che instrada ogni device al builder specifico e produce la lista finale di argomenti.

Gli indici interni sono numerici con padding a due cifre; gli ID QEMU sono identificatori separati. I tipi interni controller/namespace/iothread vengono aggiunti agli array e non sono emessi come device autonomi dal dispatcher principale.

## 2. Tipi e builder

| Tipo configurabile | Modello di costruzione | Argomenti generati |
|---|---|---|
| `ovmf-code`, `ovmf-vars`, `ide-cd`, `ide-hd` | Trasferimento parametri storage e builder drive comune. | `-drive` con file, format, cache, readonly, media, discard, aio, detect-zeroes, interface e bus se configurato. |
| `nvme` | Controller condiviso per combinazione di tipo/profilo/aio/max_ioqpairs; seriale generato; NSID assegnato da 1 a 256 per controller. | `-device nvme`, `-drive`, `-device nvme-ns`. |
| `virtio-blk` | Ogni disco è un device autonomo; il controller interno raggruppa parametri profilo/aio e può associare IOThread. Queue `{auto}` diventa il numero totale di vCPU. | `-drive`, eventuale `-object iothread`, `-device virtio-blk-pci`. |
| `scsi` | Controller virtio-scsi condiviso per tipo/profilo/queues; queue auto è calcolata come min(core, 4); IOThread opzionale. | `-drive`, eventuale `-object iothread`, `-device virtio-scsi-pci`, `-device scsi-hd`. |
| `sata` | Controller AHCI condiviso per profilo/max_ports; assegnazione porta auto o richiesta, con controllo duplicati. | `-drive`, `-device ich9-ahci`, `-device ide-hd`. |
| `network` | Driver da profilo; MAC generato casualmente se valore `{auto}`; parametri multiqueue/vectors opzionali. | `-netdev user` e `-device <driver>,netdev=...`. |
| `usb-host`, `usb-tablet`, `usb-keyboard`, `usb-mouse` | Controller raggruppato per driver; trasferisce hostbus/hostaddr/vendorid/productid e interfaccia. | `-device qemu-xhci` (o driver configurato) e device USB specifico. |

## 3. Controller e allocazioni

- **NVMe:** `generate_controller_nvme_id` include tipo, profilo, aio e max_ioqpairs; un controller può ospitare più namespace. Il contatore NSID cerca il primo ID libero da 1 a 256.
- **SATA:** controller identificato da profilo e max_ports; porte automatiche da 0 a max_ports-1. La creazione QEMU usa `ich9-ahci`; il device storage è `ide-hd`.
- **SCSI:** controller identificato da profilo e queues; IOThread creato una volta se abilitato; il device usa `scsi-hd`.
- **VirtIO Block:** l'oggetto controller interno associa l'IOThread opzionale; il builder emette il device `virtio-blk-pci` per ogni disco.
- **USB:** un controller QEMU viene emesso una volta per ID controller; i device USB vengono poi aggiunti sul controller.
- Gli array globali `*_ALLOCATIONS` e `QEMU_*_ADDED` mantengono stato durante la costruzione; il loro ciclo di vita coincide con il processo launcher.

## 4. Argomenti QEMU non legati ai device

`prepare_qemu_arguments()` compone:
- `-name`, `-machine`, `-cpu`, `-smp`, `-m`, `-rtc`, `-pidfile`;
- virtio-balloon quando HugePages non sono state allocate;
- global disable S3/S4 e layout tastiera italiana;
- canale virtio-serial/vdagent se clipboard abilitato;
- socket QMP e monitor;
- builder in ordine: device, grafica, audio, HugePages, share VirtIOFS, CPU pinning, swtpm;
- server SPICE se Remote Viewer abilitato;
- boot menu, daemonize, nodefaults, display, extra args e logging secondo configurazione.

Il builder audio attuale aggiunge sempre `ich9-intel-hda`, `hda-micro` e backend `pa`; non è condizionato da un interruttore audio nel codice letto. Il builder input non è caricato dal launcher standard.

## 5. Limiti e rischi del modello attuale

- Le richieste device sono stringhe separate da spazi: valori con spazi non sono preservati come un singolo token.
- `VM_PARAMS_EXTRA` è anch'esso tokenizzato con `read -r -a`; non è un parser shell completo e non supporta in modo generale quoting/escaping.
- Gli argomenti sono costruiti in stringhe per diversi builder; occorre testare valori con virgole, spazi e caratteri speciali.
- La generazione MAC è pseudo-casuale e non è persistita dal codice mostrato: può cambiare tra avvii quando il valore è auto.
- Il seriale NVMe è generato con timestamp e caratteri casuali; non è una costante derivata dal path disco.
- Profili e valori sono definiti in Bash e devono essere estratti come dati effettivi, non dedotti da nomi o documenti.
- Le opzioni QEMU specifiche (ad es. driver, proprietà device, backend audio, vCPU pinning) richiedono verifica su una versione QEMU identificata.

## 6. Verifiche residue

- Generare snapshot argomenti per `ubuntu.conf` e `windows.conf` senza avviare QEMU.
- Verificare combinazioni di device singole/multiple, controller condivisi e ID duplicati.
- Verificare saturazione NSID, porte SATA e queue auto.
- Verificare tutti i parametri trasferiti e quelli dichiarati ma non consumati.
- Associare ogni opzione a QEMU versioned help/docs e ad almeno un test o fixture.
- Eseguire i test di regressione in ambiente Linux controllato.


- Il seriale NVMe è costruito con `date +%s%N`, `cut`, `head /dev/urandom`, `tr` e `head -c 4`. La pipeline non verifica esplicitamente la lunghezza del suffisso casuale né ciascun exit status; i cinque invocamenti sono censiti in `inventories/external-commands.csv`.

## Rischi emersi dalla review semantica

- Per SCSI, l'ID del controller usa tipo/profilo/queues ma non include il flag `iothread`; per VirtIO Block usa tipo/profilo/aio ma non include `iothread`. Poiché il primo device crea il controller/IOThread e i successivi riutilizzano la mappa, configurazioni diverse possono condividere uno stato determinato dal primo device. È un rischio statico da riprodurre con fixture, non un difetto confermato.
- Il builder di rete usa espansioni non quotate quando aggiunge `-netdev` e `-device` all'array; il builder USB aggiunge una virgola anche se non sono presenti parametri opzionali. Entrambi i casi richiedono test degli argomenti generati.
- `generate_iothread_id`, `generate_usb_id` e `find_devices_by_params` non hanno call site eseguibili individuati nei sette moduli device esaminati; per `find_devices_by_params` è presente soltanto un esempio commentato. La ricerca repository-wide resta aperta.
- Le variabili `i`, `port` e `iothread_id` sono assegnate senza dichiarazione locale in helper di allocazione/emissione.

Vedere anche [OBS-013](../findings/code-observations.md#obs-013--builder-device-grouping-controller-e-stato-implicito) per la classificazione e le azioni suggerite.

## Riferimenti

- `modules/vm_config.sh`
- `modules/vm_device.sh`
- `modules/qemu_arguments.sh`
- `modules/device/drive.sh`
- `modules/device/network.sh`
- `modules/device/nvme.sh`
- `modules/device/sata.sh`
- `modules/device/scsi.sh`
- `modules/device/usb.sh`
- `modules/device/virtioblk.sh`
