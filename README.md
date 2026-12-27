# qemu-launch

Script Bash per preparare e avviare macchine virtuali QEMU/KVM tramite configurazioni
`.conf`. Il progetto costruisce gli argomenti QEMU a partire dalla configurazione della
VM e gestisce componenti ausiliari come VirtIOFS e swtpm.

## Requisiti

- Linux con KVM disponibile.
- QEMU (incluso il binario `qemu-system-*` adatto al guest).
- Bash.
- Python 3 (solo libreria standard), richiesto dal loader `config/load_defaults.py` eseguito all'avvio.
- Appartenenza dell'utente al gruppo `kvm`.
- `qemu-img` per creare o gestire immagini disco.
- Dipendenze aggiuntive in base alle funzionalità abilitate: `virtiofsd`, `swtpm`,
  backend grafico SPICE, OVMF/UEFI e strumenti di supporto.

L'utente deve effettuare un nuovo login dopo essere stato aggiunto al gruppo `kvm`.

## Avvio

Dalla directory del progetto:

```bash
./launch.sh -c windows.conf
```

I valori globali predefiniti sono definiti in `config/defaults.json` e validati da
`config/load_defaults.py` (Python 3 standard library). Il file `.conf` della VM viene
caricato dopo i default e può sovrascriverli. La precedenza è quindi:
`defaults.json` → configurazione VM `.conf`. Il parametro CLI `-c` seleziona il file `.conf`.

Per usare un file di configurazione differente:

```bash
./launch.sh -c percorso/della-vm.conf
```

I percorsi relativi del file di configurazione vengono risolti prima rispetto alla
directory corrente e, se non trovato, rispetto alla directory dello script.

## VM già attiva

Se il PID file identifica una VM QEMU già in esecuzione, il launcher mostra un menu
interattivo per:

1. Collegarsi alla VM esistente con Remote Viewer, se la configurazione espone SPICE.
2. Richiedere prima lo spegnimento ACPI del guest tramite QMP; se non termina entro
   il timeout, il launcher chiede conferma prima di inviare SIGTERM.
3. Uscire senza modificare la VM.

La pulizia rimuove i file runtime verificati (PID e socket), ma non elimina i dischi virtuali né lo stato persistente di TPM. Se il processo
o un socket non possono essere identificati con certezza, i relativi file vengono
conservati. Il watcher del lifecycle resta attivo anche se il terminale viene chiuso.

## Configurazione della VM

La configurazione è un file Bash `.conf` caricato con `source`: contiene quindi
assegnazioni e array Bash, non un formato dati isolato. Usare soltanto file di
configurazione fidati.

- `ubuntu.conf`: Ubuntu 26.04 Desktop, 6 GiB RAM, 4 vCPU, disco qcow2 da 64 GiB,
  ISO `ubuntu-26.04.1-desktop-amd64.iso`, display SPICE tramite Remote Viewer.
- `windows.conf`: esempio di configurazione Windows 11.

Le opzioni principali comprendono workspace e percorsi di storage, memoria e topologia
CPU, binario QEMU, firmware, CPU/macchina, TPM software (`SWTPM_*`), condivisione
VirtIOFS (`VIRTIOFS_*`) e dispositivi virtuali tramite `VM_DEVICE_REQUESTED`.

Per predisporre il disco della VM Ubuntu:

```bash
mkdir -p "$HOME/VirtualMachines/Ubuntu"
qemu-img create -f qcow2 \
  "$HOME/VirtualMachines/Ubuntu/Ubuntu.qcow2" 64G
```

Il comando crea un disco con capacità virtuale massima di 64 GiB; un'immagine qcow2
cresce man mano che il guest scrive dati. Eseguirlo una sola volta e non ripeterlo su
un disco già contenente dati.

Per i dettagli sullo storage consultare le [guide QEMU](docs/README.md#guide-tecniche)
e la [review comparativa](docs/audit/qemu-guides-review.md). Le guide correnti sono
in `docs/`; la copia storica immutabile è conservata in `docs.old/`. Nessuna delle guide
è certificata per una specifica versione QEMU.

## Grafica SPICE

La configurazione Ubuntu usa Remote Viewer collegato al socket SPICE e QXL come
dispositivo grafico. Non serve un'ISO SPICE separata.
Per il profilo `ubuntu.conf`, che usa Remote Viewer esterno su socket Unix,
l'host deve avere il supporto SPICE di QEMU e il comando `remote-viewer`. Su Ubuntu
il client è fornito dal pacchetto `virt-viewer`:

```bash
sudo apt install qemu-system-gui qemu-system-modules-spice virt-viewer
```

I nomi e la disponibilità dei pacchetti dipendono dalla release Ubuntu e dalla
provenienza della build QEMU. La modalità alternativa `DISPLAY_SPICEAPP=true`, con
`QEMU_WINDOW=true`, usa il backend QEMU `-display spice-app` e il client SPICE
predefinito; può richiedere `spice-client-gtk`. Verificarne la disponibilità con:

```bash
qemu-system-x86_64 -display help
```

Nel guest Ubuntu, installare/abilitare `spice-vdagent` se non è già presente per
clipboard e integrazione desktop:

```bash
sudo apt install spice-vdagent
```

La clipboard richiede sia il canale configurato lato QEMU sia l'agente nel guest.

## Logging

Il controllo globale è `LOG_ENABLED` nel file `.conf`:

```bash
LOG_ENABLED=false
```

- `true`: lascia attive le impostazioni di logging dei singoli componenti.
- `false`: disabilita il logging dello script (file e console), l'output di log QEMU,
  la verbosity di virtiofsd e il file di log di swtpm.

Il valore attivo è la stringa esatta `true`; qualsiasi altro valore viene trattato
come disabilitato. Per riabilitare il logging globale impostare `LOG_ENABLED=true`.
Le opzioni specifiche dei componenti restano utili quando il logging globale è attivo.

**Eccezione:** `--seccomp=log` di virtiofsd non è un normale logger applicativo e
non viene modificato da `LOG_ENABLED`. È una modalità collegata al filtro seccomp;
cambiarla può modificare il comportamento di sicurezza/compatibilità.

## Permessi e sicurezza

- L'utente deve appartenere al gruppo `kvm`.
- Il socket VirtIOFS viene creato con permessi `0660` e gruppo `kvm`: il processo
  che deve accedervi deve avere i permessi di gruppo appropriati.
- Non viene più applicato `chmod 0666` indiscriminatamente ai device USB e non viene
  installata una regola udev generalizzata per renderli accessibili a tutti. Per il
  passthrough USB configurare regole udev mirate al dispositivo e agli utenti/gruppi
  autorizzati.
- Le procedure di cleanup di QEMU, swtpm e virtiofsd validano il PID e, per i daemon
  ausiliari, verificano l'identità del processo prima di terminarlo. Se l'identità non
  può essere verificata, i file PID/socket vengono conservati per evitare di rimuovere
  risorse potenzialmente appartenenti a un altro processo.

## Test e validazione

La suite automatizzata è definita in `tests/run_linux_suite.sh`. Il workflow
[`Validate shell scripts`](.github/workflows/validate-shell.yml) la esegue su push
e pull request verso `main`. Il workflow verifica sintassi Bash, compilazione Python
e test automatizzati; non avvia QEMU/KVM né verifica hardware, passthrough o servizi
host reali. Un esito verde non equivale quindi a una validazione runtime completa.

## Documentazione

- [Indice generale della documentazione](docs/README.md)
- [Preparazione e stato della repository pubblica](docs/repository-publication.md)
- [Architettura target e migrazione Python](docs/architecture/README.md)
- [Audit Bash e registro generale dei lavori](docs/audit/README.md) · [WORKS](docs/audit/WORKS.md)
- [Gestore multi-VM testuale — TRACE-003](docs/audit/traces/TRACE-003-vm-manager.md)
- [Tracciamento autosize SPICE / Remote Viewer](AUTOSIZE_TRACKING.md) · [TRACE-001](docs/audit/traces/TRACE-001-autosize-spice.md)
- [Review comparativa delle guide QEMU](docs/audit/qemu-guides-review.md)
- [Note operative correnti](docs/operations.md) · [Baseline di audit operativo](docs/audit/operations-current.md)
