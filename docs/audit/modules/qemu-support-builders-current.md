# Builder QEMU di supporto — ricostruzione statica corrente

## Provenienza e limiti

- Repository: `Dave2K/qemu-launch`
- Branch: `fix/runtime-lifecycle-safety`
- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- HEAD documentale consultato: `18e3ab6abb8382c94214e729958281afedcef1cf`
- Metodo: lettura statica dei moduli e del chiamante `modules/qemu_arguments.sh`.
- Nessun test eseguito; nessun processo QEMU o servizio host avviato.
- Le conclusioni descrivono il codice, non la validità delle opzioni rispetto a una release QEMU.

## Pipeline di composizione

`prepare_qemu_arguments()` inizializza l'array principale e invoca, nell'ordine, i builder:

1. `build_qemu_device_args`
2. `build_qemu_graphic_args`
3. `build_qemu_audio_args`
4. `build_qemu_hugepages_args`
5. `build_qemu_share_args`
6. `build_qemu_cpu-pinning_args`
7. `build_qemu_swtpm_args`

Ogni builder viene invocato da `add_qemu_args_by_builder` con un array temporaneo passato per nome tramite nameref; gli elementi prodotti vengono aggiunti all'array principale. Dopo i builder vengono aggiunti, secondo configurazione, SPICE, boot menu, daemonize, nodefaults, display, parametri extra e logging.

Questa è la sequenza statica del codice. Non prova che ogni combinazione sia valida o accettata da QEMU.

## Builder grafico — `modules/graphic.sh`

- Se `VM_GRAPHIC_DEVICES` contiene testo non whitespace, il modulo lo divide con `read -r -a`, aggiunge i token all'array e termina senza applicare il case per OS.
- In assenza di override, `MACOS` seleziona `-vga vmware`.
- `WINDOWS` seleziona QXL con memoria esplicita quando `DISPLAY_SPICEAPP=true`, altrimenti `-vga std`.
- `LINUX` seleziona `-vga qxl` se è attivo SPICE App o Remote Viewer, altrimenti `-vga std`.
- Un OS non riconosciuto produce log errore e chiama `die`.

**Limiti:** l'override è tokenizzato per spazi e non implementa quoting/escaping generale. Le combinazioni e i valori QXL devono essere verificati contro la versione QEMU di riferimento.

## Builder audio — `modules/audio.sh`

Il builder sostituisce l'array ricevuto con tre argomenti:
- `-device ich9-intel-hda`
- `-device hda-micro,audiodev=hda`
- `-audiodev pa,id=hda,server=unix:/run/user/1000/pulse/native`

Le alternative presenti nel file sono commenti e non partecipano alla command line.

**Osservazione da verificare:** il percorso PulseAudio è letterale e contiene UID 1000; non viene ricavato dall'utente o dall'ambiente runtime. Il comportamento per sessioni con UID diverso, socket PipeWire/Pulse differenti o backend assente non è gestito in questo builder.

## HugePages — `modules/hugepages.sh`

Il modulo contiene cinque funzioni:
- `_hugepages_lock_acquire`: crea/imposta il lock condiviso in `/run/lock/qemu-launch-hugepages.lock`, apre un file descriptor e acquisisce `flock -x`.
- `_hugepages_lock_release`: rilascia il lock, chiude il descriptor e rimuove la variabile.
- `setup_hugepages`: converte la memoria richiesta, calcola le pagine, legge il target globale e il totale da `/proc/meminfo`, incrementa `HUGEPAGES_ALLOC_PATHFILE` sotto lock, registra la prenotazione, verifica l'incremento ottenuto e applica una tolleranza configurata. Aggiorna `VM_MEMORY_ALLOCATED`; crea `/dev/hugepages` e ne imposta owner e mode.
- `cleanup_hugepages`: sottrae dal target globale la prenotazione registrata, sotto lo stesso lock; se il target è inferiore alla prenotazione, lo porta a zero.
- `build_qemu_hugepages_args`: se l'allocazione è marcata riuscita, produce un backend `memory-backend-file` su `/dev/hugepages` e un nodo NUMA che lo usa.

**Effetti host:** scrittura del parametro kernel `nr_hugepages` tramite `sudo tee`, creazione e modifica permessi/ownership di `/run/lock/qemu-launch-hugepages.lock` e `/dev/hugepages`. Il lock serializza le operazioni cooperative del launcher; non impedisce modifiche concorrenti esterne al launcher.

**Punto di attenzione:** il cleanup sottrae la prenotazione dal contatore globale corrente. Se altri attori modificano quel contatore al di fuori del lock condiviso, il risultato può divergere dalla prenotazione locale. Non è stato eseguito alcun test di concorrenza.

## CPU pinning — `modules/cpu-pinning.sh`

- Modalità `off`: nessun argomento.
- Modalità `auto`: calcola il numero di vCPU e chiama `generate_auto_cpu-pinning_map`, che legge `lscpu -p=CPU,CORE,SOCKET,NODE`, raggruppa CPU per socket/core e genera una mappa.
- Mappa vuota: warning e nessun argomento.
- Le voci con forma `vcpu:pcpu[,pcpu...]` vengono tradotte in coppie `-vcpu` / `vcpu=...,affinity=...`; le voci non conformi sono ignorate con warning.

**Limiti e punti da verificare:** l'algoritmo usa iterazioni su array associativi Bash, senza ordinamento esplicito, quindi l'assegnazione generata può non essere deterministica tra esecuzioni. Il ramo di fallback assegna CPU singole; non dimostra che la topologia risultante rispetti sempre la relazione tra vCPU, thread e core configurati. La compatibilità dell'opzione QEMU `-vcpu ... affinity=...` deve essere verificata sulla versione target. Non è stata applicata alcuna affinità CPU reale.

## VirtioFS — `modules/virtiofs.sh`

- `setup_virtiofsd` esegue prima il cleanup precedente, crea la directory condivisa e ne modifica owner/mode, quindi avvia il binario virtiofsd in background.
- Gli argomenti includono `--sandbox=none`, `--seccomp=log`, `--allow-direct-io`, `--writeback`, log level e thread pool dimensionato con `nproc`.
- Registra il PID, attende il socket e modifica owner/mode del socket.
- `cleanup_virtiofsd` verifica PID, eseguibile e command line prima di inviare SIGTERM; se il PID non è verificabile o il socket risulta attivo senza PID file, conserva i residui.
- `build_qemu_share_args` aggiunge chardev e device VirtioFS; se HugePages non sono attive, aggiunge anche un backend memfd e il nodo NUMA.

**Punto di sicurezza rilevante:** `--sandbox=none` disabilita il sandbox di virtiofsd; `--seccomp=log` registra le syscall non previste invece di bloccarle. Sono scelte effettive del codice e devono essere rese esplicite nella documentazione operativa e nella valutazione del rischio. Non sono state modificate.

## TPM — `modules/swtpm.sh`

- `setup_swtpm` verifica la presenza del comando `swtpm` e della libreria `libtpms.so.0`; in caso di assenza mostra istruzioni di installazione e chiama `die`.
- Crea la directory di stato, applica mode 0700 e avvia `swtpm socket` in modalità daemon con socket Unix, stato TPM 2.0, log e PID file.
- Attende la creazione del socket e applica mode 0600.
- `cleanup_swtpm` controlla il PID file, verifica identità eseguibile/command line e invia SIGTERM; se il PID o socket non sono verificabili conserva i residui.
- `build_qemu_swtpm_args` aggiunge chardev socket, tpmdev emulator e device `tpm-tis`.

**Osservazioni:** la funzione interna `check_tpm_deps` viene definita durante l'esecuzione di `setup_swtpm` e quindi resta una definizione nella shell corrente. La gestione di stato, socket e PID ha effetti filesystem/processo; nessun servizio è stato avviato durante l'audit.


## Integrazione nel lifecycle del launcher

La lettura statica dell'ordine effettivo in `launch.sh` distingue la composizione degli argomenti dall'avvio dei servizi:

1. `setup_hugepages`;
2. `prepare_qemu_arguments`, che include anche gli argomenti VirtioFS e TPM in base alla configurazione;
3. `setup_virtiofsd`;
4. `setup_swtpm`.

Quindi VirtioFS e TPM vengono avviati **dopo** la composizione dell'array QEMU. I rispettivi builder generano gli argomenti prima che i processi ausiliari siano avviati; la generazione della command line non costituisce una verifica che socket o daemon siano già pronti. Questo ordine è quello del sorgente e non è stato verificato dinamicamente.

Nel cleanup centralizzato di `modules/misc.sh:cleanup_all` sono invocati `cleanup_hugepages`, `cleanup_virtiofsd` e `cleanup_swtpm`. I record FUN-095–FUN-110 riportano i chiamanti e le chiamate dirette rilevati. La ricerca è limitata ai call site controllati: non equivale ancora a un call graph completo dell'intero repository.

## Questioni aperte

1. Identificare release/versione QEMU e versioni virtiofsd/swtpm effettivamente supportate.
2. Verificare sintassi e disponibilità di tutte le opzioni QEMU generate.
3. Definire test isolati per gli array prodotti dai builder, senza avviare QEMU.
4. Verificare il comportamento audio su UID e socket differenti.
5. Analizzare determinismo e correttezza dell'algoritmo CPU pinning con fixture di topologia.
6. Verificare il modello di concorrenza HugePages includendo modifiche esterne al launcher.
7. Valutare esplicitamente il profilo di sicurezza virtiofsd e le scelte sandbox/seccomp.

## Riferimenti sorgente

- `modules/qemu_arguments.sh`
- `modules/graphic.sh`
- `modules/audio.sh`
- `modules/hugepages.sh`
- `modules/cpu-pinning.sh`
- `modules/virtiofs.sh`
- `modules/swtpm.sh`
