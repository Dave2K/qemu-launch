# Note operative

> **Ambito:** comportamento del launcher Bash su host Linux e note operative per guest Linux.  
> **Stato:** documento di riferimento esistente; i contenuti devono essere verificati rispetto al codice e all'ambiente effettivamente in uso prima di applicare procedure con effetti sull'host o sulle VM.

Questa pagina raccoglie il comportamento operativo introdotto nella fase di stabilizzazione del launcher. Non sostituisce l'indice generale, le guide tecniche QEMU o le procedure specifiche dell'ambiente.

## Errori e chiusura del launcher

Quando il launcher termina con un codice diverso da zero, completa prima l'eventuale
pulizia delle risorse e poi, se è collegato a un terminale, mostra
**"Errore: premi INVIO per chiudere..."** e attende INVIO. La pausa è gestita dal
terminale di controllo (`/dev/tty`), quindi resta disponibile anche se stdin è
reindirizzato. In esecuzioni non interattive, come CI o script automatizzati, la
pausa viene saltata per evitare blocchi. Sono inclusi anche gli errori iniziali
precedenti al caricamento dei moduli. In caso di errore nell'avvio di QEMU,
stdout/stderr vengono inoltrati al logger riga per riga (quindi compaiono anche
nel log dello script); se il file catturato è vuoto, viene segnalato esplicitamente.
La directory del file di cattura viene creata prima di avviare QEMU, evitando
errori di redirezione della shell.

## Profilo Ubuntu e SPICE

Il profilo presente nella repository è `ubuntu.conf`: Ubuntu 26.04 Desktop, 6 GiB RAM,
4 vCPU, disco VirtIO Block qcow2 e ISO di installazione collegata al controller SATA/AHCI integrato di Q35.
La configurazione usa `DISPLAY_REMOTE_VIEWER=true`, `DISPLAY_SPICEAPP=false` e
`QEMU_WINDOW=true`: il launcher avvia QEMU con un server SPICE su socket Unix e
apre il client esterno Remote Viewer. In questa modalità `QEMU_WINDOW` non
seleziona un backend grafico locale perché il builder sopprime `-display` quando
Remote Viewer è attivo. Entrambi i profili, `ubuntu.conf` e `windows.conf`, configurano due dispositivi QXL
nella variabile `VM_GRAPHIC_DEVICES`, con la stessa stringa:

```bash
VM_GRAPHIC_DEVICES="-device qxl-vga,vgamem_mb=64,ram_size_mb=128 -device qxl,vgamem_mb=64,ram_size_mb=128"
```

La topologia è quindi composta da un dispositivo `qxl-vga` e da un dispositivo
`qxl`. Non viene impostato `max_outputs` e non vengono fissate le risoluzioni
tramite `xres` o `yres`: il numero di dispositivi grafici non va confuso con il
numero di finestre aperte da Remote Viewer. La gestione delle risoluzioni dopo
l'avvio dipende anche dal guest e dall'integrazione SPICE installata. Canale SPICE,
clipboard e schema del socket runtime restano configurati separatamente.

Per questa modalità occorre distinguere:

- **Host:** QEMU deve supportare SPICE e deve essere disponibile `remote-viewer`
  (pacchetto `virt-viewer` sulle distribuzioni Debian/Ubuntu).
- **Trasporto:** il profilo usa `-spice unix=on,addr=...`; non richiede una porta TCP.
- **Guest:** `spice-vdagent` fornisce l'integrazione desktop e la clipboard tramite
  il canale virtio-serial/SPICE.
- **ISO guest tools:** non è necessaria un'ISO SPICE separata.

La modalità distinta `DISPLAY_SPICEAPP=true` usa il backend QEMU `-display spice-app`
quando `QEMU_WINDOW=true`; non è la modalità selezionata da `ubuntu.conf`.
La disponibilità di `spice-app` dipende dalla build QEMU e può essere controllata
con `qemu-system-x86_64 -display help`.

La clipboard richiede `VM_CLIPBOARD_ENABLED=true`, il canale QEMU e l'agente
attivo nel guest.

Il profilo contiene percorsi host specifici (`/home/davide` e la directory runtime
XDG dell'utente): prima dell'uso vanno adattati ai percorsi effettivi del sistema host.

## Logging globale

Il controllo globale è la stringa esatta `LOG_ENABLED=true` nel file `.conf`.
Qualsiasi altro valore entra nel ramo di disabilitazione.

| Componente | Quando `LOG_ENABLED=true` | Quando è diverso da `true` |
|---|---|---|
| Script | Si applicano le opzioni specifiche di file, console e livello. | Logging dello script disabilitato. |
| Log interno QEMU | `QEMU_LOG_ENABLED` può aggiungere `-D` e `-d guest_errors`. | Gli argomenti `-D/-d` non vengono aggiunti. |
| stdout/stderr QEMU | Catturati nel file diagnostico persistente configurato. | La cattura temporanea resta attiva; il file viene rimosso nei percorsi gestiti di successo e mostrato nei percorsi di errore. |
| virtiofsd | Usa il livello `VIRTIOFSD_LOG_LEVEL` configurato. | Il livello viene impostato a `off`. |
| swtpm | Scrive nel path `SWTPM_LOG_PATHFILE`. | Il target del log viene impostato a `/dev/null`. |

Il log interno QEMU (`-D/-d`) e la redirezione stdout/stderr sono canali distinti.
Disabilitare il primo non elimina la cattura temporanea usata per diagnosticare un
errore di avvio. Questa distinzione è importante: `LOG_ENABLED=false` non equivale
all'assenza assoluta di output diagnostico temporaneo.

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

Con la macchina Q35, i dispositivi `ide-cd` e `ide-hd` non devono essere generati con il backend legacy `-drive if=ide`. Il builder crea un backend `-drive if=none` e collega un frontend `ide-cd` al bus AHCI `ide.1` (oppure `ide-hd` a `ide.0`). È la topologia prevista dalla configurazione QEMU ufficiale `q35-emulated.cfg`; il test `tests/test_q35_ide_arguments.sh` controlla gli argomenti e, in CI, li prova anche con QEMU TCG reale.

I builder dei dispositivi preservano i confini degli argomenti Bash tramite array
quotati. In particolare, VirtIO Block separa l'ID del device dall'ID del controller
e riutilizza controller/IOThread allocati; un oggetto IOThread condiviso viene
emesso una sola volta. Per NVMe le opzioni del controller vengono inizializzate
esplicitamente.

Per la configurazione QEMU di dettaglio consultare le guide dedicate in questa
directory.

## Validazione

La suite automatizzata è definita in `tests/run_linux_suite.sh` ed è eseguita dal
workflow GitHub Actions `.github/workflows/validate-shell.yml` su push ai branch
configurati e su pull request verso `main`. La suite controlla sintassi Bash,
compilazione Python e test Bash con mock.

Un esito positivo della suite non dimostra che una VM sia avviabile: non sostituisce
prove runtime con QEMU/KVM, firmware, SPICE, VirtIOFS, TPM o dispositivi USB reali.
La verifica del workflow va riferita sempre allo specifico commit.
