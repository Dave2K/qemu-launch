# Modello di configurazione runtime — baseline corrente

## Provenienza e limiti

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- File primari: `config/defaults.json`, `config/load_defaults.py`, `modules/fallback_config.sh`, `modules/vm_config.sh`, `modules/vm_device.sh`, `ubuntu.conf`, `windows.conf`.
- Evidenza: statica. I valori sono letti dal repository; non è stato eseguito il launcher.
- Questo documento descrive il formato e la precedenza osservati, non definisce ancora uno schema di migrazione Python.

## 1. Livelli di configurazione

La configurazione effettiva si forma in più passaggi:

1. **Default JSON:** `config/defaults.json` contiene una porzione dei default generali; `config/load_defaults.py` valida schema/versione/tipi e stampa assegnazioni Bash quotate.
2. **Applicazione nel launcher:** `launch.sh` acquisisce l'output del loader e lo applica tramite `eval`.
3. **File VM:** il file passato con `-c` viene eseguito con `source`; può leggere ambiente, usare espansioni Bash e definire array.
4. **Fallback Bash:** `fallback_config.sh` completa i valori mancanti, normalizza `VM_OS_TYPE`, crea costanti e default per device e calcola path runtime.
5. **Valori derivati runtime:** parsing dei device, assegnazione ID/controller, allocazione HugePages e generazione degli argomenti QEMU.

Il file VM è codice Bash, non JSON/YAML né un documento passivo. La compatibilità richiede di preservare le semantiche di shell oppure introdurre un import esplicito e sicuro: non eseguire file legacy arbitrari per convertirli.

## 2. Chiavi gestite dal loader JSON

Il loader dichiara `config_version=1` e accetta solo le sezioni/chiavi elencate qui:

| Sezione JSON | Chiave | Variabile Bash | Tipo | Default corrente |
|---|---|---|---|---|
| logging | enabled | LOG_ENABLED | boolean | true |
| qemu | daemonize | QEMU_DAEMONIZE | boolean | false |
| qemu | require_sudo | QEMU_REQUIRE_SUDO | boolean | false |
| qemu | log_enabled | QEMU_LOG_ENABLED | boolean | true |
| qemu | binary | QEMU_BIN_PATHFILE | string | qemu-system-x86_64 |
| runtime | temp_directory | WORKSPACE_TEMP_PATH | string | /tmp |
| runtime | pid_file_suffix | QEMU_PID_FILE_SUFFIX | string | _qemu.pid |
| runtime | qmp_socket_suffix | QEMU_QMP_SOCKET_SUFFIX | string | _qemu_qmp.socket |
| runtime | monitor_socket_suffix | QEMU_MONITOR_SOCKET_SUFFIX | string | _qemu_monitor.socket |
| runtime | swtpm_pid_suffix | SWTPM_PID_SUFFIX | string | _swtpm.pid |
| runtime | swtpm_socket_suffix | SWTPM_SOCKET_SUFFIX | string | _swtpm.socket |
| runtime | virtiofs_socket_suffix | VIRTIOFSD_SOCKET_SUFFIX | string | _virtiofsd.socket |
| timeouts | startup | QEMU_STARTUP_TIMEOUT | integer > 0 | 10 |
| timeouts | shutdown | QEMU_SHUTDOWN_TIMEOUT | integer > 0 | 15 |
| timeouts | auxiliary_process | AUXILIARY_PROCESS_TIMEOUT | integer > 0 | 5 |

Il loader rifiuta sezioni/chiavi sconosciute, tipi diversi da quelli attesi, stringhe vuote e timeout interi non positivi. Il valore booleano viene emesso come `true/false`; gli altri valori sono quotati con `shlex.quote`.

**Limiti verificati del loader:** le singole chiavi dello schema non sono obbligatorie: sezioni/chiavi omesse non producono assegnazioni e possono essere completate dai fallback Bash. Il controllo `data.get("config_version") != 1` non verifica il tipo: in Python `True == 1`, quindi il valore JSON booleano `true` può superare il controllo. Il loader non valida esistenza/scrivibilità dei path né esistenza del binario QEMU; quest'ultimo controllo è demandato a `verify_dependencies()`. `test_defaults.sh` controlla quattro assegnazioni generate, non questi casi limite.


## 3. Fallback generali

Tra i fallback definiti in `fallback_config.sh`:
- nome VM `QEMU_Manager`; nome sanitizzato sostituendo gli spazi con underscore;
- `VM_OS_TYPE` obbligatorio e normalizzato in maiuscolo; valori accettati WINDOWS, LINUX, MACOS;
- workspace `.`, directory temporanea `/tmp`;
- macchina `q35,accel=kvm`, CPU `host`, memoria `4G`, topologia CPU 1 core × 1 thread × 1 socket;
- CPU pinning disabilitato, QEMU daemonize disabilitato, finestra QEMU abilitata;
- VirtIOFS, HugePages e swtpm disabilitati;
- SPICE port 5902 e parametri TCP localhost come fallback, se non sovrascritti;
- binario QEMU `qemu-system-x86_64`, virtiofsd `/usr/lib/qemu/virtiofsd`;
- QMP, monitor, PID e socket ausiliari collocati sotto `WORKSPACE_TEMP_PATH`, con suffissi forniti dal JSON;
- `SUDO_CMD` è `sudo` solo se `QEMU_REQUIRE_SUDO=true`.

I default dei parametri device sono distinti dai default generali e sono indicizzati per coppia tipo/profilo.

## 4. Configurazione dei dispositivi

Il file VM definisce `VM_DEVICE_REQUESTED` come array di stringhe, ad esempio `type=nvme file=...`. `vm_config.sh`:
- divide ciascuna richiesta usando lo spazio come separatore;
- interpreta `type`, `profile` e parametri `key=value`;
- valida tipo, profilo e parametri contro gli elenchi definiti in `fallback_config.sh`;
- applica prima i default del profilo `default`, poi quelli del profilo richiesto, infine i parametri espliciti;
- registra il risultato in `VM_CONFIG`.

`vm_device.sh` trasforma successivamente `VM_CONFIG` in `VM_DEVICES`, allocando ID, controller, namespace e IOThread quando necessari. I builder device producono poi gli argomenti QEMU.


### Dettagli semantici del parser e punti aperti

- Per ogni device il parser applica prima i parametri del profilo `default`, poi quelli del profilo selezionato (se diverso da `default`), infine gli override espliciti. In caso di chiave ripetuta, la scrittura successiva sovrascrive quella precedente in `VM_CONFIG`.
- Il campo `id` non è obbligatorio nel parser: `has_id` viene impostato ma non viene letto. Se l'ID non è presente o è vuoto, `build_vmdevices()` passa un valore vuoto ad `add_device()`, che genera un ID. Un `id` esplicito viene invece trasferito come parametro.
- `get_config_count()` conta gli indici distinti presenti; `add_config()` assegna `count + 1`. Il codice presuppone quindi indici contigui, condizione vera nel normale inserimento sequenziale ma non garantita da una mappa prepopolata con buchi.
- Alcuni cicli non dichiarano `local` per la variabile iteratore. In Bash `item` (`array_contains`), `param` (`parse_and_register_config`) e `index_requested` (`build_vmconfig`) vengono assegnate senza dichiarazione locale e, nel percorso standard osservato, ricadono nello scope globale. `key` (`get_config_count` e `register_params_from_profile`) è invece context-dependent: per lo scope dinamico Bash può risolversi nel `key` locale del chiamante; in assenza di tale variabile, la scrittura è globale. Sono registrate come scritture implicite in `inventories/globals.csv` (VAR-142–VAR-145).
- `tests/test_defaults.sh` verifica il loader JSON, non il parsing di `VM_DEVICE_REQUESTED`; al momento non è stato associato un test diretto del parser in `tests/`.

Questi rilievi sono statici. Le condizioni limite (chiavi duplicate, indici non contigui, variabili globali preesistenti) non sono state eseguite come test.

### Dettagli semantici del parser e punti aperti

- Per ogni device il parser applica prima i parametri del profilo `default`, poi quelli del profilo selezionato (se diverso da `default`), infine gli override espliciti. In caso di chiave ripetuta, la scrittura successiva sovrascrive quella precedente in `VM_CONFIG`.
- Il campo `id` non è obbligatorio nel parser: `has_id` viene impostato ma non viene letto. Se l'ID non è presente o è vuoto, `build_vmdevices()` passa un valore vuoto ad `add_device()`, che genera un ID. Un `id` esplicito viene invece trasferito come parametro.
- `get_config_count()` conta gli indici distinti presenti; `add_config()` assegna `count + 1`. Il codice presuppone quindi indici contigui, condizione vera nel normale inserimento sequenziale ma non garantita da una mappa prepopolata con buchi.
- Alcuni cicli non dichiarano `local` per la variabile iteratore. In Bash queste assegnazioni restano nella shell globale: `item` (`array_contains`), `key` (`get_config_count` e `register_params_from_profile`), `param` (`parse_and_register_config`) e `index_requested` (`build_vmconfig`). Sono registrate come scritture implicite in `inventories/globals.csv` (VAR-142–VAR-145).
- `tests/test_defaults.sh` verifica il loader JSON, non il parsing di `VM_DEVICE_REQUESTED`; al momento non è stato associato un test diretto del parser in `tests/`.

Questi rilievi sono statici. Le condizioni limite (chiavi duplicate, indici non contigui, variabili globali preesistenti) non sono state eseguite come test.

### Conseguenza del parser attuale

Poiché ogni stringa device è divisa sugli spazi senza un parser di quoting, un valore contenente spazi non è preservato come singolo parametro. La documentazione delle configurazioni deve dichiarare questa limitazione finché il parser non cambia. Non inferire che tutte le sintassi shell siano supportate solo perché il file di configurazione è Bash.

## 5. Profili device osservati

I profili dichiarati sono `default`, `performance`, `extreme`. I default principali includono:
- OVMF code/vars: formato raw e interfaccia pflash; code readonly.
- IDE CD: raw, cache none, readonly, media cdrom, interfaccia ide.
- IDE HD: qcow2, cache writethrough, media disk, interfaccia ide.
- NVMe: qcow2, writeback, discard unmap, aio io_uring, max_ioqpairs 16.
- VirtIO Block: qcow2, cache none, queue 1, discard unmap, aio native; profili performance/extreme impostano queue auto e IOThread.
- SCSI: qcow2, writeback, aio threads, discard unmap, queue 1; profili performance/extreme possono abilitare code auto e IOThread.
- SATA: qcow2, writeback, max_ports 6, porta auto, discard unmap, aio threads.
- Network: e1000 e MAC auto nel profilo default; virtio-net-pci, multiqueue e vectors nel profilo performance.
- USB: controller qemu-xhci e interfaccia specifica per host/tablet/keyboard/mouse.

Questi sono valori del codice, non garanzie di compatibilità con ogni release QEMU. La compatibilità degli argomenti deve essere verificata separatamente.

## 6. Configurazioni versionate

- `ubuntu.conf`: profilo guest LINUX, 6 GiB, 2 core × 2 thread, QEMU daemonizzato, Remote Viewer, clipboard, VirtIO Block e IDE CD, rete performance; HugePages, VirtIOFS e swtpm disabilitati.
- `windows.conf`: profilo guest WINDOWS, 8 GiB, 4 core × 2 thread, QEMU daemonizzato, Remote Viewer, TPM e VirtIOFS abilitati, grafica QXL, NVMe e rete performance.

I percorsi assoluti presenti nei due file sono specifici dell'ambiente dell'autore e non costituiscono default portabili.



## 7. Valori dei profili VM

| Parametro | `ubuntu.conf` | `windows.conf` |
|---|---|---|
| `VM_NAME` / `VM_OS_TYPE` | Ubuntu / LINUX | VM-Windows / WINDOWS |
| Memoria / SMP | 6G; 1 socket × 2 core × 2 thread | 8G; 1 socket × 4 core × 2 thread |
| `QEMU_DAEMONIZE` / `QEMU_NODEFAULTS` | true / true | true / true |
| `QEMU_WINDOW` / `QEMU_LOG_ENABLED` | false / true | true / false |
| `QEMU_BOOT_MENU_ENABLED` / `DISPLAY_REMOTE_VIEWER` | true / true | true / true |
| Clipboard / swtpm | true / false | true / true |
| VirtIOFS / HugePages | false / false | true / false |
| CPU pinning | off | off |
| Graphics | default builder | QXL VGA + QXL |
| Device requests | USB keyboard/tablet, VirtIO Block, IDE CD, network | OVMF code/vars, USB keyboard/tablet, NVMe, network |
| CPU | host | host + Hyper-V feature list |
| SPICE | Unix socket; fixed runtime path | Unix socket; XDG_RUNTIME_DIR fallback |

Le righe commentate degli ISO Windows non sono device attivi. `HYPERV_FEATURES` è presente soltanto nel profilo Windows; il commento che lo associa a QEMU 11.1.3 non è una verifica di compatibilità.



## 8. Parsing e valori degli array VM_DEVICE_REQUESTED

I file VM definiscono `VM_DEVICE_REQUESTED` come array Bash di stringhe. `build_vmconfig()` scorre gli elementi e `parse_and_register_config()` li separa con `IFS=' ' read -ra`: il primo campo `type=` è obbligatorio; `profile=` è facoltativo e in assenza viene usato il profilo `default`. Il parser rifiuta tipi, profili e chiavi non presenti negli elenchi supportati. Applica prima i default del profilo `default`, poi quelli del profilo selezionato e infine i valori espliciti dell'elemento.

Il parser non è quote-aware: le stringhe vengono divise sugli spazi letterali, quindi valori/path contenenti spazi non sono rappresentabili in modo affidabile. Non esiste uno schema di tipo/range per i valori; i parametri obbligatori mancanti vengono rilevati successivamente da `get_config_param()` durante la costruzione dei device. I file `.conf` sono comunque eseguiti con `source` prima del parsing.

| Profilo | Elementi attivi |
|---|---|
| Ubuntu | `usb-keyboard`, `usb-tablet`, `virtio-blk` performance su disco qcow2, `ide-cd` ISO Ubuntu, `network` performance |
| Windows | `ovmf-code`, `ovmf-vars`, `usb-keyboard`, `usb-tablet`, `nvme` su disco qcow2, `network` performance con MAC esplicito |

Le tre voci `ide-cd` commentate nel profilo Windows non vengono caricate. La grafica QXL Windows è definita separatamente in `VM_GRAPHIC_DEVICES`, non nell'array `VM_DEVICE_REQUESTED`.

## 9. Punti da verificare

- Contratto esatto e casi limite del parser delle stringhe device.
- Precedenza e comportamento dei fallback quando una variabile è vuota rispetto a non impostata.
- Chiavi device dichiarate supportate ma non consumate da alcun builder.
- Tipi e vincoli effettivi di ogni parametro, non soltanto il nome.
- Path relativi e spazi nei path.
- Coerenza tra `VM_DEVICE_TYPES_SUPPORTED`, tipi effettivamente gestiti nel dispatch e profili presenti.
- Snapshot degli argomenti QEMU per le due configurazioni, senza avviare guest reali.
- Compatibilità QEMU delle opzioni e dei driver, da associare a versioni effettivamente installate/supportate.

## Riferimenti

- `config/defaults.json`
- `config/load_defaults.py`
- `modules/fallback_config.sh`
- `modules/vm_config.sh`
- `modules/vm_device.sh`
- `ubuntu.conf`
- `windows.conf`
- `modules/qemu_arguments.sh`
- `modules/device/*.sh`


## 8. Fallback Bash e limiti dei parametri

`fallback_config.sh` viene caricato dopo il file VM. Le espressioni `${VAR:=default}` completano variabili non impostate o vuote; non costituiscono una validazione del tipo o del dominio. Alcuni valori vengono invece derivati da altri parametri (per esempio `VIRTIOFS_HOST_PATH` da `WORKSPACE_PATH` e `SWTPM_STATE_PATH` da `STORAGE_PATH`). La condizione `LOG_ENABLED=false` forza inoltre alcuni sottosistemi di logging a disabilitarsi.

`VM_NAME_SANITIZED` sostituisce soltanto gli spazi con underscore. Non vengono rimossi slash, `..` o altri caratteri dal nome prima di comporre i path runtime; il valore deve quindi essere trattato come input fidato fino a una validazione dedicata. I parametri stringa QEMU (machine, CPU, SPICE, graphics, extra args e device options) non vengono validati contro una versione QEMU nel fallback.
