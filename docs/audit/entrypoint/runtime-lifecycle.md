# Audit del lifecycle runtime Bash

> Stato: **prima ricostruzione basata sui sorgenti del branch `docs/python-migration-blueprint`**.  
> Baseline esaminata: commit `9d5945a7e03b43dd9c862ec0ff6e8076b280722e`.  
> Questo documento descrive il comportamento osservato nel codice. Non certifica ancora la parità funzionale e non autorizza la sostituzione del launcher Bash.

## 1. Perimetro e sorgenti

Il punto d'ingresso applicativo è `launch.sh`. Il launcher carica moduli da `modules/`, importa una configurazione shell (attualmente `windows.conf` per default) e avvia QEMU.

Sorgenti primari coinvolti nel percorso di avvio:

- `launch.sh`: bootstrap, parsing CLI, caricamento moduli, orchestrazione e invocazione QEMU.
- `modules/logging.sh`, `modules/error_handling.sh`: logging, trap e propagazione degli errori.
- `modules/fallback_config.sh`: default globali, catalogo dei tipi dispositivo, profili e parametri.
- `modules/host_info.sh`, `modules/sw_support.sh`, `modules/misc.sh`: rilevamento host, verifiche e utility operative.
- `modules/vm_config.sh`, `modules/vm_device.sh`: trasformazione della configurazione dichiarata in dispositivi interni.
- `modules/qemu_arguments.sh` e i moduli device: generazione della command line QEMU.
- `modules/hugepages.sh`, `modules/virtiofs.sh`, `modules/swtpm.sh`, `modules/cpu-pinning.sh`, `modules/graphic.sh`, `modules/audio.sh`: preparazione di risorse e opzioni opzionali.
- `tools.sh`, `tools_utils.sh`: interfaccia di gestione post-avvio, separata dal percorso principale di bootstrap.
- `windows.conf`: esempio di configurazione effettivamente caricato dal launcher.

I file in `script-test/` e `script_passtrough/` non sono invocati dal percorso ordinario di `launch.sh` sulla base del grafo di `source` osservato. Vanno sottoposti ad audit separato prima di decidere se integrarli, mantenerli come strumenti esterni o dismetterli.

## 2. Bootstrap e risoluzione della configurazione

Ordine osservato:

1. Calcola `SCRIPT_PATH` dalla posizione di `launch.sh` e `MODULES_PATH` da essa. Il launcher non dipende quindi dalla directory corrente per trovare i moduli.
2. Imposta valori minimi di logging e carica `logging.sh` e `error_handling.sh`.
3. Installa le trap di errore/uscita e registra `SCRIPT_MAIN_PID`.
4. Definisce `die()`, che normalizza il codice di uscita e invia `USR1` al processo principale per propagare errori provenienti da command substitution/subshell.
5. Legge l'opzione `-c`; il valore predefinito è `windows.conf`. Non è definita una CLI generale per nome VM o operazioni create/delete/list.
6. Per un percorso relativo non trovato nella directory corrente, tenta il percorso relativo a `SCRIPT_PATH`. Se il file non esiste termina con errore.
7. Esegue `source` sul file di configurazione e poi su `fallback_config.sh`.

**Implicazione architetturale:** la configurazione Bash è codice eseguibile, non un documento dati. L'equivalente Python non deve eseguire o importare file `.conf` come codice. Il formato TOML proposto deve essere letto come dati, validato contro uno schema e convertito in modelli tipizzati.

La configurazione d'esempio contiene valori di workspace e storage assoluti, risorse CPU/memoria, opzioni QEMU, TPM/VirtIOFS e un array di dichiarazioni dispositivo. Le impostazioni mancanti vengono completate dai default di `fallback_config.sh`.

## 3. Controlli preliminari e caricamento moduli

Prima di caricare i moduli funzionali, `launch.sh` verifica che l'utente appartenga al gruppo `kvm`. In seguito controlla l'eventuale PID file:

- legge il PID tramite `sudo cat`;
- verifica che sia numerico e che `/proc/<pid>` esista;
- risolve `/proc/<pid>/exe`;
- se il binario corrisponde a `qemu-system-*`, rifiuta un secondo avvio;
- se il PID file è obsoleto o non identifica QEMU, lo rimuove tramite sudo.

Carica poi i moduli in un ordine esplicito: HugePages, misc, host info, supporto software, utils, VirtIOFS, CPU pinning, swtpm, grafica, audio, argomenti QEMU, configurazione VM e dispositivi VM. Il modulo input è presente ma il suo caricamento è commentato.

Dopo il caricamento esegue `init_logging`. Il logging può reindirizzare i descrittori standard verso un file e conservarne copie per il ripristino in `cleanup_logging`.

## 4. Sequenza di avvio osservata

Le fasi sono invocate attraverso `run_timed_step`, che registra inizio, durata in millisecondi ed esito. Un errore in una fase è seguito da `die`.

| Ordine | Fase | Responsabilità osservata |
|---:|---|---|
| 1 | Rilevamento hardware host | `detect_host_info` raccoglie informazioni CPU/virtualizzazione, parametri kernel e dati utili al passthrough. |
| 2 | Configurazione VM | `build_vmconfig` interpreta `VM_DEVICE_REQUESTED`, valida tipo/profilo/parametri e popola `VM_CONFIG`. |
| 3 | Configurazione dispositivi | `build_vmdevices` carica dinamicamente `modules/device/*.sh`, converte `VM_CONFIG` in `VM_DEVICES` e invoca gli attach handler per categoria. |
| 4 | Verifica privilegi | `verify_sudo_privileges`. La semantica dettagliata e i comandi privilegiati vanno registrati nell'audit del modulo supporto. |
| 5 | Verifica dipendenze | `verify_dependencies`. Elenco completo e versioni minime non sono ancora formalizzati in questo documento. |
| 6 | Verifica moduli kernel | `verify_kernel_modules`. Moduli richiesti e policy di caricamento da dettagliare. |
| 7 | Verifica ambiente | `check_environment` controlla gruppo KVM, `/dev/kvm`, HugePages quando abilitate e flag di virtualizzazione CPU. Può proporre modifiche interattive con sudo. |
| 8 | Pulizia precedente | `cleanup_all` rimuove processi/risorse residue secondo le verifiche di identità e stato. |
| 9 | Preparazione HugePages | `setup_hugepages`; il launcher esplicita che deve precedere VirtIOFS e la costruzione degli argomenti QEMU. |
| 10 | Preparazione argomenti QEMU | `prepare_qemu_arguments` costruisce una lista ordinata di argomenti. |
| 11 | Inizializzazione VirtIOFS | `setup_virtiofsd`, se abilitato. |
| 12 | Inizializzazione TPM | `setup_swtpm`, se abilitato. |
| 13 | Permessi dispositivi | `fix_permissions` verifica e può modificare permessi di device USB/block e di `/dev/kvm`. |
| 14 | Riepilogo VM | `show_vm_info` mostra risorse, servizi, dispositivi e socket. |
| 15 | Avvio QEMU | Invoca il binario configurato con l'array di argomenti costruito. |

L'ordine non è intercambiabile: HugePages precede la composizione degli argomenti e l'avvio dei servizi; i servizi ausiliari devono essere pronti prima che QEMU venga eseguito.

## 5. Modello di configurazione e dispositivi

La pipeline dei dispositivi ha due rappresentazioni globali distinte:

- `VM_CONFIG`: elementi richiesti dalla configurazione, con chiavi composte da indice, famiglia e parametro.
- `VM_DEVICES`: elementi normalizzati e completati con ID e parametri effettivi, usati dai builder QEMU.

`parse_and_register_config` separa i token su spazi, interpreta `key=value`, richiede `type`, valida il tipo e il profilo e applica i default. Un parametro senza `=` viene registrato come stringa `true`. Il profilo `default` viene applicato sempre; un profilo non-default viene applicato solo se esiste una definizione per quel tipo.

`build_vmdevices` carica i moduli device e instrada i tipi verso handler specifici: firmware/IDE, NVMe, VirtIO block, SCSI, SATA, rete e USB. Tipi interni come controller, namespace e iothread possono essere ignorati nel passaggio di attach principale perché sono gestiti come dipendenze.

**Rischio di compatibilità da preservare o correggere deliberatamente:** la tokenizzazione per spazi non rappresenta in modo robusto valori contenenti spazi o quoting complesso. La migrazione non deve riprodurre accidentalmente questo parser come formato di configurazione Python.

## 6. Costruzione degli argomenti QEMU

`prepare_qemu_arguments` produce una lista ordinata, non una stringa shell. La base include nome VM, machine, CPU, SMP, memoria, RTC e PID file. Aggiunge poi, secondo le condizioni:

- balloon VirtIO quando l'allocazione HugePages non è riuscita;
- opzioni globali per disabilitare suspend/hibernate e layout tastiera;
- canale virtio-serial e agente clipboard quando abilitato;
- socket QMP e monitor HMP su UNIX;
- argomenti prodotti dai builder device, grafica, audio, HugePages, share, CPU pinning e TPM;
- boot menu, daemonize, nodefaults, display e logging QEMU.

I builder aggiungono coppie/elementi alla lista e i device builder consultano `VM_DEVICES`. Questo modello a lista deve essere mantenuto in Python: invocazione diretta del processo con argv, senza concatenare una command line da interpretare tramite shell.

Il launcher salva inoltre una copia testuale degli argomenti in `qemu_args.txt` nella directory dello script. È un side effect diagnostico; non è il meccanismo con cui QEMU riceve gli argomenti e non è necessario per l'avvio.

## 7. Servizi e risorse esterne

### HugePages

Il launcher invoca `setup_hugepages` prima dei builder QEMU. L'esito influenza almeno la quantità di memoria effettivamente assegnata e l'aggiunta del balloon. `cleanup_all` delega il rilascio a `cleanup_hugepages`. Devono essere verificati in un audit dedicato: ripristino del valore precedente di `nr_hugepages`, gestione di allocazioni parziali, pagine preesistenti e concorrenza con altre VM.

### VirtIOFS

`setup_virtiofsd` è eseguito dopo la preparazione degli argomenti e prima di QEMU. Configurazione e fallback definiscono binario, socket, log, path host, tag guest e opzioni chardev/device. La pulizia è affidata a `cleanup_virtiofsd`.

### swtpm

`setup_swtpm` viene invocato dopo VirtIOFS. Configura stato TPM, socket e PID file; il builder QEMU aggiunge il backend/dispositivo TPM. La pulizia è affidata a `cleanup_swtpm`.

I contratti Python da definire per ciascun servizio sono: validazione, prepare, start, readiness/health check, stop e cleanup. Il cleanup deve essere idempotente e non deve terminare processi che non appartengono alla sessione corrente.

## 8. Avvio QEMU e modalità di esecuzione

Il processo viene invocato con `$SUDO_CMD "$QEMU_BIN_PATHFILE" "${qemu_arguments[@]}"`. Se il logging QEMU è abilitato, stdout/stderr sono rediretti nel file dedicato; altrimenti vengono scartati.

### Foreground

Con `QEMU_DAEMONIZE=false`, la chiamata QEMU resta in primo piano. Al termine viene registrato successo o errore e lo script esce con il codice del processo. La trap EXIT esegue la pulizia finale, salvo che sia stata disabilitata/non ancora abilitata.

### Daemon

Con `QEMU_DAEMONIZE=true`:

1. QEMU riceve l'opzione `-daemonize`.
2. Un codice di uscita non-zero viene trattato come fallimento.
3. Il launcher attende il PID file con polling limitato e legge il PID.
4. Avvia un watcher in subshell che controlla il processo e, quando termina, chiama `cleanup_all`.
5. Imposta `SCRIPT_CLEANUP_READY=false` nel processo principale per evitare che la sua trap termini la VM appena avviata.

Il watcher è quindi parte integrante del lifecycle daemon e non è un dettaglio di logging. La migrazione deve definire un supervisore esplicito con ownership chiara del processo e dei servizi.

## 9. Error handling e cleanup

`script_install_error_handling` installa trap per EXIT, ERR, INT, TERM e USR1. Gli errori non gestiti producono diagnostica con codice, riga e comando; nelle subshell/command substitution l'errore viene inoltrato al PID principale con USR1.

La trap EXIT:

- disabilita le trap per evitare ricorsione;
- chiama `cleanup_all` se la pulizia è pronta e non è già stata eseguita;
- chiama `cleanup_logging`;
- in caso di errore interattivo può attendere il tasto `q`, senza consentire a Ctrl+C di interrompere quell'attesa.

`cleanup_all` verifica il PID file e l'identità dell'eseguibile prima di inviare SIGTERM. Attende fino a circa 10 secondi. Se QEMU è ancora attivo, non invia automaticamente SIGKILL, conserva il PID file e rinvia la pulizia di HugePages, VirtIOFS e TPM per non rimuovere risorse ancora utilizzate. Se QEMU non risulta attivo, procede con la pulizia dei servizi e delle HugePages.

**Invariante di sicurezza:** mai terminare un PID basandosi soltanto sulla presenza di un PID file; verificare PID numerico, esistenza del processo e identità del binario. Non rimuovere socket/stato/risorse ausiliarie mentre QEMU è ancora in esecuzione.

## 10. Interfaccia di gestione separata

`tools.sh` e `tools_utils.sh` offrono funzioni di gestione della VM già avviata: verifica PID/QEMU, comandi sul monitor tramite `socat`, lettura di parametri da `/proc/<pid>/cmdline`, informazioni CPU/memoria/storage/rete/USB/PCI/chardev, shutdown guest e terminazione esplicita del processo.

Questa superficie è distinta dal launcher e va modellata come interfaccia/servizio di controllo. Il monitor HMP è usato tramite socket UNIX; la configurazione abilita anche QMP. L'architettura Python dovrebbe privilegiare QMP per operazioni strutturate, mantenendo HMP solo dove necessario per compatibilità.

La gestione di un catalogo di VM (list/create/delete) non è implementata dal flusso di `launch.sh` osservato: è una responsabilità applicativa distinta da progettare per la futura CLI/TUI.

## 11. Side effect, privilegi e dipendenze

Side effect visibili nel percorso di avvio:

- lettura di `/proc/cpuinfo`, `/proc/cmdline`, `/proc/<pid>`, `/dev/kvm` e stato host;
- creazione/sovrascrittura di log e `qemu_args.txt`;
- creazione e rimozione di PID file e socket;
- avvio/terminazione di QEMU, virtiofsd e swtpm;
- possibile modifica di permessi/ownership di device e directory;
- possibile modifica della quantità HugePages;
- uso di sudo per operazioni privilegiate e per ispezione/gestione di processi.

Tra i comandi esterni direttamente visibili nei sorgenti esaminati: `groups`, `grep`, `sudo`, `cat`, `readlink`, `rm`, `date`, `sleep`, `mkdir`, `stat`, `realpath`, `bc`, `socat`, `kill`, `chown`, `chmod`, `modprobe` e il binario QEMU. Questo elenco è preliminare, non la distinta completa di tutte le dipendenze dei moduli.

La presenza di `SUDO_CMD` come stringa di comando e la sua espansione come prefisso non deve essere portata in Python. Usare API di processo con argv esplicito, privilegi elevati limitati alle singole operazioni e nessuna shell implicita.

## 12. Mappatura iniziale verso Python

| Responsabilità Bash | Destinazione Python candidata | Nota |
|---|---|---|
| Bootstrap, fasi e stato sessione | `core/runtime` | Orchestratore e state machine; primo componente da implementare dopo l'audit completo. |
| Trap, `die`, codici uscita | `core/errors`, `core/runtime` | Eccezioni tipizzate e cleanup garantito. |
| Logging | `core/logging` | Handler console/file e livelli configurabili. |
| `fallback_config.sh`, `windows.conf` | `config/` | TOML, schema versionato e validazione senza esecuzione di codice. |
| `vm_config.sh`, `vm_device.sh` | `config/`, `devices/` | Modelli tipizzati e normalizzazione dispositivi. |
| `qemu_arguments.sh`, builder device | `qemu/arguments`, `devices/` | Builder deterministici che restituiscono argv. |
| `launch.sh` invocazione QEMU | `qemu/process` | Gestione subprocess, PID e segnali. |
| `tools_utils.sh`, monitor | `qemu/qmp`, `interfaces/cli` | QMP preferito, HMP fallback esplicito. |
| `host_info.sh`, verifiche host | `host/` | Separare interrogazioni read-only da modifiche. |
| `hugepages.sh`, `cpu-pinning.sh` | `host/memory`, `host/cpu` | Operazioni host esplicite e reversibili. |
| `virtiofs.sh`, `swtpm.sh` | `services/virtiofs`, `services/tpm` | Lifecycle di processi ausiliari indipendente. |
| `tools.sh` | `interfaces/cli` e servizi di controllo | UI testuale prima di una TUI; GUI fuori scope corrente. |

## 13. Rischi e decisioni da non codificare implicitamente

1. **Configurazione eseguibile:** `source windows.conf` equivale a eseguire codice. TOML deve essere puro dato.
2. **Parser dispositivo fragile:** split per spazi, quoting e valori booleani impliciti vanno formalizzati nello schema.
3. **Privilegi distribuiti:** sudo è usato in più moduli e per operazioni differenti. Serve inventario comando-per-comando e policy least-privilege.
4. **Cleanup condizionale:** non cancellare risorse di servizi mentre QEMU è vivo; preservare il PID file in caso di arresto non riuscito.
5. **Watcher daemon:** definire chi possiede il processo e chi esegue cleanup in caso di crash del launcher.
6. **PID reuse/race:** il controllo PID seguito da segnale non è atomico. La soluzione Python dovrà ridurre le race e usare identificatori di processo robusti dove disponibili.
7. **Risorse condivise:** HugePages e permessi device possono essere condivisi con altre VM/processi; non ripristinare valori globali senza ownership.
8. **Socket e percorsi:** socket, PID e log sono configurabili o derivati da nome VM; definire directory runtime, permessi, collisioni e pulizia.
9. **QMP/HMP:** entrambi i socket vengono creati; l'interfaccia attuale usa HMP/socat. Il passaggio a QMP richiede test dei comandi e delle risposte.
10. **Gestione VM:** create/list/delete e registro VM non fanno parte del launcher attuale; non confondere queste feature con il runtime di una singola VM.

## 14. Lacune dell'audit e prossimi passi

Questa prima ricostruzione segue il percorso di controllo principale e i contratti visibili nei file letti. Non è ancora l'inventario completo di tutte le funzioni, variabili globali, comandi esterni, parametri e side effect.

Prima di implementare `core/runtime` completare:

- catalogo di tutte le funzioni e delle dipendenze tra moduli;
- inventario di variabili globali e array associativi, con writer/reader;
- audit dedicato di `sw_support.sh`, `hugepages.sh`, `virtiofs.sh`, `swtpm.sh` e `cpu-pinning.sh`, inclusi tutti i percorsi di errore;
- audit di ogni builder device e della command line risultante per ciascun tipo;
- audit sicurezza di `fix_permissions`, script passthrough e comandi privilegiati;
- matrice di test per foreground, daemon, QEMU già attivo, PID file obsoleto, errore di avvio, stop normale, timeout e cleanup parziale;
- collegamento di ogni comportamento ai test/evidenze della baseline Bash.

**Criterio di uscita dell'audit runtime:** ogni fase deve avere input, output, errori, exit status, side effect, dipendenze e responsabilità di cleanup documentati. Solo dopo si definisce il contratto Python di `core/runtime`. Il launcher Bash resta la baseline fino a parità dimostrata.
