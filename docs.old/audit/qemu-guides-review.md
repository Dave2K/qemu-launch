# Review delle guide QEMU legacy

## Provenienza e limiti

- Baseline del codice: `2eed9966793983613aeb767597947670108cf6cc`.
- File documentali esaminati: `docs/bus_object.md`, `docs/drive.md`, `docs/nvme.md`, `docs/comandi_vari.md`.
- Codice confrontato: `modules/device/drive.sh`, `virtioblk.sh`, `scsi.sh`, `sata.sh`, `nvme.sh`, `modules/qemu_arguments.sh`.
- Evidenza: confronto statico tra esempi delle guide e argomenti costruiti dal codice.
- Nessun comando QEMU è stato eseguito. Nessuna opzione è stata certificata rispetto a una release QEMU.

## Versione QEMU

La repository non dichiara una versione QEMU supportata o una matrice di compatibilità. Il default è il nome `qemu-system-x86_64`; i profili correnti puntano a un path assoluto, ma non fissano una versione. Il controllo dipendenze verifica la disponibilità/eseguibilità del binario, non la versione o le proprietà dei singoli parametri.

**Conseguenza:** le guide restano materiale tecnico storico. Sintassi, opzioni, default e disponibilità devono restare `UNVERIFIED` finché non viene definita la versione target.

## Confronto per documento

| Documento | Evidenza nel codice corrente | Valutazione |
|---|---|---|
| `bus_object.md` | I backend disco vengono generati con `-drive`. Gli `-object` osservati nei builder sono oggetti come `iothread`; il codice non genera l'esempio `-object driver=qcow2,...` della guida. | Esempio non rappresentativo del builder corrente; semantica QEMU dell'esempio da verificare. |
| `drive.md` | `drive.sh` trasferisce file, format, cache, readonly, media, discard, aio, detect_zeroes, interface e bus; costruisce `-drive`. | La guida elenca molte più opzioni (snapshot, index, serial, write-verify, driver, file.locking, blocksize, file.nocache, discard.zeroes_data, aio-nr) che il builder generico non espone. Non è una matrice delle opzioni supportate dal launcher. |
| `nvme.md` | `nvme.sh` genera un controller `nvme` con ID/serial/max_ioqpairs, un `-drive` e un namespace `nvme-ns` con `bus=$controller_id`. L'NSID è allocato da 1 a 256; il seriale generato è composto da prefisso, timestamp e caratteri casuali. | La struttura controller/drive/namespace è coerente a livello generale; l'esempio della guida usa ID e notazione bus diversi (`nvme0.0`). Le altre proprietà e i default non sono tutti implementati né verificati. |
| `comandi_vari.md` | Contiene comandi manuali di diagnostica host e installazione pacchetti (IOMMU, lspci, OVMF, HugePages, lscpu, dmidecode, NVIDIA). Non è invocato dal launcher. | Appunti operativi autonomi; non sono dipendenze automatiche né procedure approvate. `apt install` modifica l'host e non è stato eseguito. |

## Argomenti effettivamente costruiti dai builder

### Drive generico

La funzione `qemu_drive_attach_device` mappa i parametri interni a `-drive`:

- `file`, `format`, `cache`, `readonly`, `media`;
- `discard`, `aio`, `detect_zeroes`, `if`;
- `bus`, quando valorizzato (con rimozione del suffisso porta).

Non trasferisce dal profilo generico i parametri ulteriori elencati in `drive.md`. Altri builder possono aggiungere parametri specifici con `-device`.

### VirtIO Block

`virtioblk.sh` aggiunge `-drive` tramite il builder comune e `-device virtio-blk-pci` con drive/id, num-queues e, se richiesto, IOThread. I controller IOThread sono emessi come `-object iothread`.

### SCSI e SATA

- SCSI: backend `-drive`, controller `virtio-scsi-pci`, device `scsi-hd`; `rotation_rate` viene passato al device.
- SATA: controller `ich9-ahci` e device `ide-hd` collegato al bus/porta allocati.

Questi dettagli descrivono ciò che il codice genera; non certificano la compatibilità con una release QEMU.

### NVMe

`nvme.sh`:
1. raggruppa i dispositivi in controller in base a profilo, AIO e max_ioqpairs;
2. genera un seriale;
3. alloca un NSID libero da 1 a 256;
4. genera `-device nvme,id=...,serial=...,max_ioqpairs=...`;
5. genera il backend `-drive`;
6. genera `-device nvme-ns,drive=...,nsid=...,bus=$controller_id`.

La guida mostra un controller con ID statico `nvme0` e bus `nvme0.0`; il builder corrente usa ID generati e passa il controller ID senza suffisso `.0`. La validità del valore bus va verificata sulla versione QEMU target prima di dichiarare la guida conforme.

## Decisioni e verifiche residue

1. Non riscrivere o certificare le guide finché non è definita una versione QEMU supportata.
2. Separare le opzioni effettivamente esposte dal launcher dalle opzioni generiche documentate da QEMU.
3. Verificare ogni esempio contro la documentazione ufficiale della versione target.
4. Eseguire, solo in ambiente controllato e dopo autorizzazione, test di parsing QEMU non distruttivi; non avviare VM né modificare host durante questa fase documentale.
5. Conservare le guide originali in `docs.old/` durante la successiva migrazione.
