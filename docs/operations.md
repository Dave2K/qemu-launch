# Note operative

> **Ambito:** comportamento del launcher Bash su host Linux e note operative per guest Linux.  
> **Stato:** documento di riferimento esistente; i contenuti devono essere verificati rispetto al codice e all'ambiente effettivamente in uso prima di applicare procedure con effetti sull'host o sulle VM.

Questa pagina raccoglie il comportamento operativo introdotto nella fase di stabilizzazione del launcher. Non sostituisce l'indice generale, le guide tecniche QEMU o le procedure specifiche dell'ambiente.

## Profilo Kubuntu e SPICE

Questa sezione descrive il profilo Kubuntu 26.04 citato nelle note operative: 8 GiB di RAM,
8 vCPU, disco VirtIO Block qcow2 e ISO di installazione come CD-ROM IDE. Il profilo
imposta `VM_OS_TYPE=LINUX`; il builder grafico del launcher seleziona QXL quando
`DISPLAY_SPICEAPP=true`. Il file `kubuntu.conf` non risulta presente nella repository
di questa revisione: non considerare il profilo un file di configurazione disponibile
senza prima verificarne la presenza nell'ambiente locale.

SPICE non richiede un'ISO da montare nel guest. Occorre distinguere:

- **Host Ubuntu:** installare i componenti QEMU grafici, i moduli SPICE e il client
  GTK. Sulle release che forniscono questi pacchetti:
  `sudo apt install qemu-system-gui qemu-system-modules-spice spice-client-gtk`.
- **Backend host:** il launcher passa `-display spice-app`, che avvia il client SPICE
  predefinito. Verificare che il backend sia elencato da
  `qemu-system-x86_64 -display help`. La disponibilità dipende dalla build QEMU e
  dai pacchetti della release.
- **Guest Kubuntu:** `spice-vdagent` fornisce l'integrazione desktop, inclusa la
  clipboard tramite il canale virtio-serial/SPICE. Installarlo nel guest con
  `sudo apt install spice-vdagent` se non è già installato.
- **ISO guest tools:** non è necessaria un'ISO SPICE separata per questa integrazione.

Il profilo abilita `VM_CLIPBOARD_ENABLED=true`; ciò configura il canale lato QEMU,
ma la clipboard dipende anche dal backend SPICE host e dall'agente nel guest.

## Logging globale

Impostare nel file di configurazione della VM:

```bash
LOG_ENABLED=false
```

Con il valore esatto `false` (e, in generale, con qualsiasi valore diverso dalla
stringa esatta `true`) vengono disattivati:

| Componente | Comportamento |
|---|---|
| Script | Logging su file e console disabilitato |
| QEMU | Log QEMU e redirezione dell'output standard su file disabilitati |
| virtiofsd | Livello di verbosity impostato a `off` |
| swtpm | Output del file di log indirizzato a `/dev/null` |

Per lasciare attive le impostazioni dei singoli componenti impostare
`LOG_ENABLED=true`. In tal caso fanno fede anche le opzioni specifiche, ad esempio
`QEMU_LOG_ENABLED` e `VIRTIOFSD_LOG_LEVEL`.

### Seccomp di virtiofsd

L'opzione `--seccomp=log` è distinta dal normale logging di virtiofsd: riguarda il
comportamento del filtro seccomp e non viene disattivata dall'interruttore globale.
Non rimuoverla o modificarla senza una valutazione separata delle implicazioni di
sicurezza e compatibilità.

## VirtIOFS

Il socket Unix di virtiofsd viene limitato a:

- modalità `0660`;
- gruppo `kvm`.

L'utente/processo che usa il socket deve quindi avere accesso tramite proprietario o
gruppo. Se l'avvio o la connessione falliscono con `Permission denied`, verificare
gruppo, proprietario e permessi del socket, oltre ai permessi sul percorso condiviso.

Il cleanup usa il PID file associato al socket e verifica che il PID sia numerico,
che il processo sia `virtiofsd` e che la command line corrisponda al socket atteso.
Se il controllo fallisce o il processo non termina, il cleanup si interrompe e
conserva PID file e socket: non eliminare manualmente questi file senza aver prima
verificato il processo.

## swtpm

Anche il cleanup di swtpm valida il PID e verifica eseguibile e socket atteso prima
di inviare segnali. Se il processo non è identificabile con certezza o resta attivo
dopo SIGTERM, i file associati vengono conservati. Se esiste un socket ma manca il
PID file, il socket non viene rimosso automaticamente.

## HugePages condivise tra più VM

Le modifiche a `/proc/sys/vm/nr_hugepages` sono serializzate tramite il lock
`/run/lock/qemu-launch-hugepages.lock` (permessi `0660`, proprietario `root:kvm`). Il lock protegge la sequenza di lettura,
incremento e verifica durante l'avvio, e la sequenza di lettura e decremento durante
il cleanup: due istanze del launcher non devono più conteggiare reciprocamente le
pagine riservate.

Il launcher mantiene separati:
- le pagine effettivamente allocate, usate per determinare la memoria passata a QEMU;
- le pagine richieste e riservate, usate per ripristinare il contatore globale al
  cleanup.

Il lock coordina le istanze di Qemu Launch. Modifiche manuali o effettuate da altri
strumenti al contatore HugePages non partecipano a questo lock e devono essere
coordinate esternamente.

## QEMU e PID file

Il PID letto dal PID file viene validato e associato alla VM tramite eseguibile,
opzione `-name` e percorso `-pidfile`. La verifica distingue un processo
corrispondente, un mismatch certo e un'identità non verificabile. Un errore di
lettura di `/proc` o di `readlink` non viene considerato un mismatch: in questo
caso il cleanup conserva il PID file e le risorse runtime.

Il watcher daemon ricontrolla l'identità del processo, non soltanto l'esistenza
del PID. Se l'identità diventa non verificabile, sospende la pulizia automatica.
Il cleanup invia SIGTERM e attende per il valore configurato in
`QEMU_SHUTDOWN_TIMEOUT`; non invia SIGKILL automaticamente. Se il PID file è
assente, non leggibile o non valido, le risorse runtime vengono conservate perché
non è possibile dimostrare che QEMU sia terminato.

Un PID file non è, da solo, prova sufficiente che un processo appartenga alla VM:
non terminare manualmente un PID senza aver verificato binario, nome VM e
command line.

## USB passthrough

Il launcher non rende più tutti i device USB accessibili globalmente con
`chmod 0666` e non installa una regola udev generica. Per usare un dispositivo USB
come passthrough:

1. identificare vendor ID e product ID del dispositivo;
2. creare una regola udev specifica per quel dispositivo;
3. assegnare accesso soltanto all'utente o al gruppo autorizzato;
4. ricaricare le regole udev e riconnettere il dispositivo;
5. verificare i permessi effettivi sotto `/dev/bus/usb`.

Evitare regole che concedono accesso in lettura/scrittura a tutti i dispositivi USB.

## Argomenti e dispositivi storage

I builder dei dispositivi preservano i confini degli argomenti Bash tramite array
quotati. In particolare, VirtIO Block separa l'ID del device dall'ID del controller
e riutilizza controller/IOThread allocati; un oggetto IOThread condiviso viene
emesso una sola volta. Per NVMe le opzioni del controller vengono inizializzate
esplicitamente.

Per la configurazione QEMU di dettaglio consultare le guide dedicate in questa
directory.

## Validazione

La validazione viene eseguita manualmente sull'host Linux: controllare la sintassi
degli script Bash e Python ed eseguire i test di regressione locali. Non vengono
utilizzati workflow o GitHub Actions per questo repository. Un esito positivo dei
controlli statici non dimostra che la VM sia avviabile: eseguire anche test runtime
sul sistema host con la combinazione effettiva di controller, dischi, IOThread,
VirtIOFS, TPM e USB.
