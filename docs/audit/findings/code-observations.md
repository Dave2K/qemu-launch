# Osservazioni strutturali sul codice — baseline corrente

## Provenienza

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Evidenza: analisi statica.
- Non sono state applicate correzioni al codice.

## OBS-001 — Funzioni duplicate tra moduli

Le seguenti funzioni sono dichiarate sia in `modules/misc.sh` sia in `modules/utils.sh`:

| Funzione | Dichiarazione in misc.sh | Dichiarazione in utils.sh |
|---|---:|---:|
| `kb_to_mb` | 456 | 36 |
| `kb_to_gb` | 462 | 42 |
| `get_total_vcpus` | 468 | 48 |
| `device_file_exists` | 308 | 56 |
| `device_file_writable` | 314 | 62 |

Nel caricamento standard di `launch.sh`, `misc.sh` viene caricato prima di `utils.sh`. In Bash la seconda dichiarazione sostituisce la definizione precedente nel contesto globale della shell. Le implementazioni osservate sono equivalenti per queste funzioni, ma la duplicazione rende l'ownership ambiguo e può produrre divergenze future.

**Azione suggerita:** valutare una sola definizione canonica per funzione e un solo modulo proprietario. Non modificare in questa attività.

## OBS-002 — Helper con effetto host senza chiamanti

`modules/utils.sh:fix_kvm_perms` contiene una procedura che modifica permessi KVM/HugePages e applica `chown -R` al workspace. La ricerca nel branch corrente ha restituito soltanto la dichiarazione della funzione, senza chiamanti.

**Valutazione:** non risulta parte del flusso standard osservato. L'operazione ricorsiva sarebbe ad alto impatto se invocata.

**Azione suggerita:** mantenere esplicita la condizione di helper non usato e decidere separatamente se rimuoverlo, riscriverlo o testarlo.

## OBS-003 — Parser configurazione a token separati da spazi

`modules/vm_config.sh:parse_and_register_config` usa `IFS=' ' read -ra` per dividere ogni richiesta device. `modules/qemu_arguments.sh` applica una tokenizzazione analoga a `VM_PARAMS_EXTRA`; `modules/graphic.sh` tokenizza `VM_GRAPHIC_DEVICES` con `read -r -a`.

**Valutazione:** il parser non implementa una grammatica di quoting/escaping generale. I valori contenenti spazi non sono preservati come un unico token.

**Azione suggerita:** specificare il formato ammesso e creare test di confine; eventuale parser più robusto è una modifica applicativa separata.

## OBS-004 — Modulo input presente ma non caricato

`modules/input.sh` dichiara `build_qemu_input_args`, ma il relativo `source` in `launch.sh` è commentato. Inoltre il builder non compare nella lista `qemu_builders` di `prepare_qemu_arguments()`.

**Valutazione:** il builder input non partecipa al flusso di generazione argomenti attualmente osservato. I dispositivi tastiera/tablet configurati come USB sono invece gestiti da `modules/device/usb.sh`.

**Azione suggerita:** documentare la distinzione tra modulo presente e funzionalità attiva; non riattivare il builder senza una decisione separata.

## OBS-005 — Inventario dichiarazioni non equivale a call graph

`function-declarations-current.csv` elenca 173 dichiarazioni rilevate staticamente nei file Bash esaminati. I campi chiamanti, chiamate, input/output, globali, effetti ed error handling sono volutamente `UNVERIFIED`.

**Valutazione:** il file è un inventario di simboli e linee, non un'analisi di flusso. Le funzioni annidate e le ridefinizioni richiedono attenzione; il numero di dichiarazioni non equivale al numero di API pubbliche.

**Azione suggerita:** completare i campi per gruppi funzionali e registrare separatamente le funzioni non raggiungibili dal flusso runtime.

## OBS-006 — Prima tranche del catalogo funzioni process manager

È stata completata una review statica puntuale delle otto funzioni dichiarate in `modules/process_manager.sh` e trasferita in `inventories/functions.csv` con intervalli di riga, tipo, input/output, globali, effetti collaterali ed error handling.

La relazione interna è parziale: le chiamate dirette tra funzioni del modulo sono registrate, mentre i chiamanti esterni sono stati annotati solo dove già verificati in `launch.sh` e `tools.sh`. Il call graph globale resta incompleto. I test associati (`TST-006`, `TST-007`) sono mock e restano NOT_RUN nell'inventario dei test; non costituiscono verifica con processi QEMU reali.

**Azione suggerita:** estendere lo stesso livello di review ai moduli runtime successivi e verificare i chiamanti con una ricerca sull'intero branch.

## OBS-007 — Catalogazione logging ed error handling

La review statica di `modules/logging.sh` ed `modules/error_handling.sh` ha aggiunto 13 funzioni al catalogo. Sono distinti il core `_log`, i wrapper, l'apertura/ripristino dei file descriptor e l'installazione dei trap.

I chiamanti dei wrapper non sono ancora enumerati. Il contratto dei trap dipende dal contesto shell e richiede verifica dei call site e dei percorsi di uscita; la catalogazione non equivale a test dinamico.

**Azione suggerita:** proseguire con moduli di configurazione e builder, poi verificare i chiamanti sull'intero branch.

## OBS-008 — Catalogazione delle funzioni di configurazione VM

Le 20 dichiarazioni di `modules/vm_config.sh` sono state trasferite in `functions.csv`. Le relazioni di chiamata interne individuate dalla lettura statica sono riportate; i riferimenti esterni sono limitati ai file controllati (`launch.sh` e `modules/vm_device.sh`).

Input/output, globali, effetti e contratti di errore non sono stati completati e restano `UNVERIFIED`. La catalogazione non esegue né interpreta le configurazioni Bash.

**Azione suggerita:** analizzare puntualmente `modules/vm_device.sh` e poi i builder device, verificando i chiamanti sull'intero branch.

## Riferimenti

- `modules/misc.sh`
- `modules/utils.sh`
- `modules/vm_config.sh`
- `modules/qemu_arguments.sh`
- `modules/graphic.sh`
- `modules/input.sh`
- `launch.sh`
- `docs/audit/inventories/function-declarations-current.csv`
