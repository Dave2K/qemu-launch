# TRACE-005 — Ricostruzione verificata e migrazione della documentazione

## Identificazione

- **ID:** TRACE-005
- **Titolo:** Ricostruire la documentazione a partire dal comportamento effettivo del codice
- **Descrizione:** analizzare il codice e le verifiche disponibili, confrontare i risultati con la documentazione attuale conservata in `docs/` e nella snapshot immutabile `docs.old/`, quindi realizzare una nuova documentazione canonica in `docs/`.
- **Data apertura/registrazione:** 2026-12-26 21:52 UTC
- **Data inizio effettivo:** 2026-12-26 21:52 UTC
- **Data conclusione:** Non concluso.
- **Stato:** In lavorazione.
- **Motivo dello stato:** attività avviata su richiesta esplicita; completata la prima ricognizione del branch, della struttura documentale e di alcune fonti primarie. La ricognizione statica iniziale del launcher, dei principali moduli e dei test è documentata; restano da completare gli inventari puntuali, le verifiche dinamiche e il confronto completo con la documentazione storica.
- **Ultimo aggiornamento:** 2026-12-26 (ora UTC non registrata)

## Obiettivo

Produrre una nuova documentazione canonica, coerente con il comportamento effettivo di qemu-launch e supportata da evidenze. Conservare integralmente la documentazione precedente in `docs.old/` come riferimento storico e materiale di confronto, senza considerarla automaticamente corretta.

## Ambito

- Inventario completo di sorgenti, configurazioni, test, strumenti e documentazione.
- Fissare una baseline riproducibile sul branch operativo.
- Ricostruire comportamento, responsabilità, dipendenze, configurazione, lifecycle, processi, risorse, sicurezza ed effetti collaterali.
- Distinguere evidenza statica, dinamica e documentale/esterna.
- Confrontare ogni affermazione rilevante della vecchia documentazione con codice e test.
- Registrare conferme, conferme parziali, informazioni obsolete, contraddizioni e punti non verificabili.
- Costruire progressivamente la nuova `docs/` e aggiornare gli indici e i riferimenti.
- Verificare guide QEMU rispetto alle versioni effettivamente dichiarate/supportate, senza inventare una matrice di compatibilità.

## Fuori ambito e vincoli

- Nessuna modifica al comportamento applicativo senza autorizzazione separata.
- Nessuna esecuzione di procedure che modificano l'host, incluse procedure VFIO/IOMMU, GRUB, initramfs, driver o udev.
- Non eseguire configurazioni Bash come codice per estrarne i dati.
- Non dichiarare verificato un comportamento sulla sola base della presenza di codice o di una descrizione storica.
- Non rimuovere documenti storici o riferimenti prima di averne verificato la conservazione e aggiornato i link.
- Non promuovere automaticamente proposte architetturali o opzioni QEMU non verificate a fatti implementati.

## Criteri di completamento

- Baseline e inventario dei file riproducibili.
- Sorgenti e test classificati per ruolo e ambito.
- Comportamenti principali ricostruiti con riferimenti puntuali al codice.
- Differenze tra codice, test e documentazione precedente registrate e classificate.
- Affermazioni della nuova documentazione collegate a evidenze e al relativo livello di verifica.
- Nuova `docs/` completa nei limiti dell'ambito concordato, con indici e link validi.
- Vecchia documentazione conservata in `docs.old/` senza perdita di contenuto o provenienza.
- Guide QEMU con ambito/versioni e stato di verifica espliciti.
- Revisione finale di contenuti, link, stati e coerenza con il repository.

## Dipendenze e impedimenti

- Accesso al branch operativo e ai commit sorgente.
- Test eseguibili e ambiente Linux controllato per le verifiche dinamiche.
- Versione QEMU e dipendenze di riferimento da identificare prima di certificare le guide tecniche.
- Eventuali comportamenti dipendenti da hardware o privilegi possono restare BLOCKED fino a verifica su host dedicato.

## Baseline e riferimenti iniziali

- **Repository:** `Dave2K/qemu-launch`
- **Branch:** `fix/runtime-lifecycle-safety`
- **Commit iniziale:** `2eed9966793983613aeb767597947670108cf6cc`
- **Baseline audit storica esistente:** `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` (non assumere che descriva il branch corrente).
- **Documenti/sorgenti:** `README.md`, `docs/`, `launch.sh`, `modules/`, `config/`, configurazioni VM, `tests/`, `script-test/`, `script_passtrough/`.

## Cronologia

La cronologia è append-only.

| Data/ora UTC | Evento |
|---|---|
| 2026-12-26 21:52 | Avviata la ricognizione remota. Verificato branch `fix/runtime-lifecycle-safety`, HEAD `2eed9966793983613aeb767597947670108cf6cc`, 154 voci nell'albero Git e assenza di `docs.old/`. |
| 2026-12-26 21:52 | Rilevata una prima incongruenza: la scheda storica di `launch.sh` descrive `windows.conf` come configurazione predefinita, mentre il sorgente corrente richiede esplicitamente `-c`. La scheda è riferita a una baseline precedente e non va usata come descrizione del branch corrente. |
| 2026-12-26 21:52 | Rilevata una seconda differenza di baseline: la documentazione di audit dichiara `cbf56b4`, mentre il branch corrente contiene `modules/process_manager.sh` e una directory `tests/` non rappresentati nella source map storica. Da riallineare prima di trarre conclusioni globali. |
| 2026-12-26 21:52 | Prima lettura degli indici, standard comuni, standard audit, specifiche architetturali, traceability e guide QEMU. Nessun file storico è stato spostato. |
| 2026-12-26 21:52 | Analisi statica iniziale di `launch.sh`, process manager, configurazione, builder QEMU, moduli host/servizi e suite test. Confermato che il launcher carica i default JSON tramite helper Python, richiede `-c`, esegue il file VM con `source`, carica il process manager e orchestra servizi, argomenti e QEMU. La suite corrente contiene test Bash con mock per cleanup, process identity e QMP; non sono stati eseguiti in questo ambiente. |
| 2026-12-26 21:52 | Ulteriori differenze documentali: la matrice di parità e le specifiche architetturali sono blueprint Python, non descrizioni di un package Python già presente; il tree corrente non contiene `src/qemu_launch/` né `pyproject.toml`. Il documento operativo dichiara correttamente l'assenza di workflow CI nel tree osservato. |
| 2026-12-26 21:52 | Creato il primo registro delle discrepanze documentali, con cinque voci iniziali e distinzione tra contraddizione, baseline obsoleta, conferma parziale e contenuto non verificato. Il registro è indicizzato nell'area Audit. |
| 2026-12-26 21:52 | Completata una prima mappa statica delle responsabilità dei moduli runtime e dei builder device; registrato che `input.sh` non è caricato dal launcher e che `fix_kvm_perms` non ha chiamanti nel branch corrente. La mappa è indicizzata nell'audit moduli. |
| 2026-12-26 21:52 | Documentato il modello di configurazione: default JSON validati da Python, file VM eseguito via `source`, fallback Bash, parsing delle richieste device e profili. Rilevata la limitazione statica dei token separati da spazi per le richieste device e `VM_PARAMS_EXTRA`; aggiunta al registro delle discrepanze. |
| 2026-12-26 21:52 | Creata la prima matrice degli effetti host: moduli kernel, permessi KVM/USB/block, HugePages, virtiofsd, swtpm, cleanup e script host non caricati dal launcher. Evidenziati `--sandbox=none` e `--seccomp=log` come scelte di isolamento da sottoporre a review. Nessuno script host è stato eseguito. |
| 2026-12-26 21:52 | Ricostruita staticamente la pipeline dei dispositivi: richieste testuali, registrazione VM_CONFIG, allocazione VM_DEVICES e generazione degli argomenti QEMU. Documentati controller NVMe/SATA/SCSI/USB, namespace, IOThread e builder VirtIO Block/rete/storage. Le opzioni QEMU restano non certificate finché non viene fissata la versione di riferimento. |
| 2026-12-26 21:52 | Analizzati gli strumenti runtime secondari: menu USB, HMP/QMP, verifiche PID, shutdown guest, SIGTERM/SIGKILL e diagnostica. Registrate le correzioni privilegiate dei permessi socket e dei nodi USB. Nessuna operazione host è stata eseguita. |
| 2026-12-26 21:52 | Estratte 173 dichiarazioni di funzione con percorso e riga nella baseline corrente. Registrate duplicazioni tra `misc.sh` e `utils.sh`, un helper con side effect senza chiamanti trovati e la distinzione tra modulo input presente e non caricato. I campi call graph e globali restano UNVERIFIED. |
| 2026-12-26 21:52 | Aggiunta una mappa separata per il tree corrente e distinta la baseline storica da quella corrente negli indici. La mappa storica non è stata riscritta. |
| 2026-12-26 21:52 | Creata la ricostruzione statica del lifecycle corrente: bootstrap, configurazione eseguibile, sequenza di preparazione, controllo identità, QMP, foreground/daemon, watcher e cleanup. Aggiunto il link nell'indice entrypoint. I test runtime restano NOT TESTED. |
| 2026-12-26 (ora UTC non registrata) | Riallineati gli indici dell'audit alla distinzione tra baseline del codice (`2eed996...`) e HEAD documentale del branch. Chiarito che il CSV delle 173 dichiarazioni è un inventario statico di simboli, mentre `functions.csv`, `globals.csv`, `dependencies.csv` e `side-effects.csv` restano da popolare. Corretta la tabella dell'indice inventari. Nessun sorgente applicativo modificato. |
| 2026-12-26 (ora UTC non registrata) | Classificati staticamente i sette test Bash e il runner Linux. Popolato `test-cases.csv` con setup, input, aspettative, side effect e stato NOT_RUN. Rilevato che i test di ambiente/permessi sostituiscono `sudo` con mock e che il test QMP usa un server Unix socket fittizio; ciò descrive il perimetro del test, non un esito di esecuzione. La suite non è stata eseguita. |
| 2026-12-26 (ora UTC non registrata) | Avviato l'inventario dei globali: registrate le dichiarazioni top-level in `modules/fallback_config.sh` e le dichiarazioni esplicite in `error_handling.sh`, `logging.sh`, `process_manager.sh` e `host_info.sh` (141 voci). Lettori/scrittori, lifetime effettivo e dipendenze restano UNVERIFIED; il registro non è completo per gli altri moduli. |
| 2026-12-26 (ora UTC non registrata) | Popolata la prima mappa delle dipendenze di caricamento: 26 archi `source`/esecuzione espliciti da launcher, tools e caricamento dinamico dei builder. L'ordine di caricamento è staticamente documentato; dipendenze funzionali, cicli e call graph restano da verificare. `input.sh` è registrato come source commentato, non come dipendenza attiva. |
| 2026-12-26 (ora UTC non registrata) | Popolato `side-effects.csv` con 29 operazioni rappresentative: modifiche a gruppi e permessi, HugePages, directory condivise, socket, PID file, processi, moduli kernel e procedure VFIO/GRUB. Le voci sono statiche e marcate STATIC_REVIEW_REQUIRED; privilegi, rollback e rischi di concorrenza richiedono completamento puntuale. Le procedure host non sono state eseguite. |
| 2026-12-26 (ora UTC non registrata) | Verificata la consistenza strutturale dei quattro registri popolati: 141 righe globali, 26 dipendenze, 29 side effect e 8 casi di test, con numero di colonne coerente per ogni riga e baseline sorgente uniforme. Verificati anche i link interni dei documenti aggiornati: nessun riferimento mancante. Questa verifica è strutturale, non sostituisce la review semantica né l'esecuzione dei test. |

| 2026-12-26 (ora UTC non registrata) | Analizzato in dettaglio `modules/process_manager.sh` e verificati i contratti statici delle otto funzioni dichiarate: ispezione `/proc`, controllo identità QEMU, ripristino PID file, comandi QMP e ricerca delle istanze. Popolata la prima tranche di `functions.csv` con intervalli di riga, input/output, globali, effetti e test associati. I chiamanti sono solo parziali e marcati come tali; nessun esito dinamico è stato attribuito. La ricognizione ha inoltre confermato che i test collegati usano processi/socket simulati, non QEMU reale. Nessun sorgente applicativo modificato. |

| 2026-12-26 (ora UTC non registrata) | Estesa la review statica a `modules/logging.sh` e `modules/error_handling.sh`: aggiunte 13 funzioni a `functions.csv`, con intervalli, ruolo, relazioni dirette note, globali e side effect. I chiamanti dei wrapper di logging e i contratti completi di errore restano da verificare nei call site; non sono stati attribuiti esiti dinamici. Nessuna modifica applicativa e nessuna esecuzione dei test. |

| 2026-12-26 (ora UTC non registrata) | Censite le 20 funzioni di `modules/vm_config.sh` in `functions.csv`, con intervalli di riga, riferimenti esterni rilevati e chiamate interne staticamente individuate. Non sono stati inferiti input/output, globali, side effect o contratti di errore non ancora analizzati: tali campi restano `UNVERIFIED`. Il parsing della configurazione non è stato eseguito e nessun file `.conf` è stato caricato come codice durante l'audit. |

| 2026-12-26 (ora UTC non registrata) | Aggiunte 53 dichiarazioni a `functions.csv`: 28 funzioni di `modules/vm_device.sh`, 23 funzioni dei builder in `modules/device/*.sh` e 3 funzioni in `modules/qemu_arguments.sh`. Sono stati registrati gli intervalli di riga, le chiamate dirette tra i file analizzati e i riferimenti esterni trovati nel sottoinsieme esaminato. Questo non è ancora un call graph completo del repository: i chiamanti esterni possono mancare e input/output, globali, side effect e contratti di errore restano `UNVERIFIED`. Il builder QEMU instrada i tipi di dispositivo verso builder specifici e aggiunge argomenti a un array; nessun processo QEMU è stato avviato. |

| 2026-12-26 (ora UTC non registrata) | Verificato nuovamente HEAD del branch: `39b6dde49b54fec1f273f5f2c06529c36c4fc131`. Estesa la review statica a `graphic.sh`, `audio.sh`, `hugepages.sh`, `cpu-pinning.sh`, `virtiofs.sh`, `swtpm.sh` e alla sequenza di `prepare_qemu_arguments()`. Documentati i contratti osservabili, gli effetti host, i punti di attenzione su audio UID 1000, lock/contatore HugePages, determinismo CPU pinning e opzioni sandbox/seccomp VirtioFS. Aggiunta la scheda `modules/qemu-support-builders-current.md` e aggiornati indici, osservazioni e piano. Nessun test eseguito, nessun servizio/QEMU avviato e nessuna modifica applicativa.

| 2026-12-26 (ora UTC non registrata) | Esteso `functions.csv` da 94 a 110 record aggiungendo le funzioni dei moduli grafica, audio, HugePages, CPU pinning, VirtioFS e swtpm; inclusa separatamente la funzione annidata `check_tpm_deps`. Corretto l'intervallo di `setup_swtpm` per includere il corpo della funzione annidata. I record hanno chiamanti ancora UNVERIFIED; le righe sono classificazioni statiche e non test. Aggiornati conteggi e registro lavori.

| 2026-12-26 (ora UTC non registrata) | Verificati i call site dei 16 record aggiunti: launcher, `prepare_qemu_arguments()`, `cleanup_all()` e chiamate interne dei moduli. Aggiornati callers/callees dove il collegamento è stato trovato; lo stato resta PARTIAL perché la ricerca non è esaustiva sull'intero repository. Documentato l'ordine di setup HugePages → VirtioFS → TPM e il relativo cleanup centralizzato. Nessun test o servizio eseguito.

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica delle 20 funzioni di `modules/vm_config.sh`: registrati input/output, relazioni dirette, mutazioni di `VM_CONFIG`, contratti di errore statici e chiamanti noti. Rilevate tre variabili di iterazione globali nel percorso standard (`item`, `param`, `index_requested`) e una variabile `key` a scope dinamico dipendente dal chiamante; aggiunte come VAR-142–VAR-145 in `globals.csv` e collegate alle funzioni. Documentati ID facoltativo, prevalenza degli override, assunzione di indici contigui e assenza di test diretti del parser. Nessuna configurazione Bash eseguita e nessuna modifica applicativa.

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica delle 28 funzioni di `modules/vm_device.sh`: registrati contratti di lettura/scrittura di `VM_DEVICES`, chiavi, ID, conteggi, trasformazione `VM_CONFIG` → `VM_DEVICES`, dispatch e output dei helper. Rilevate variabili senza scope locale (`module`, `index_config`, `device_type`, `index`, oltre a `key`/`param` context-dependent), aggiunte a `globals.csv` (VAR-146–VAR-149 e aggiornamento VAR-143/144). La ricerca nei sette builder device non ha trovato chiamanti eseguibili per `find_devices_by_params`, `generate_iothread_id` e `generate_usb_id`; la ricerca repository-wide resta aperta. Nessun test eseguito.

| 2026-12-26 (ora UTC non registrata) | Rettificato il conteggio dei builder device: i sette file `modules/device/*.sh` contengono 22 funzioni, non 23. Le 53 dichiarazioni della tranche precedente sono quindi 28 in `vm_device.sh` + 22 nei builder device + 3 in `qemu_arguments.sh`. Corretti OBS-009, piano e prossimo passo; la cronologia precedente resta conservata come evento storico e questa voce ne chiarisce il conteggio. |

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica delle 22 funzioni nei sette moduli `modules/device/*.sh`: trasferimento parametri, allocazione controller/namespace/porte, ID, emissione QEMU e stato condiviso. Aggiornati i record FUN-070–FUN-091. Inventariate 12 mappe associative globali (VAR-150–VAR-161) e tre ulteriori variabili implicite (`i`, `port`, `iothread_id`, VAR-162–VAR-164). Registrati rischi statici per il grouping SCSI/VirtIO quando cambia `iothread`, espansioni non quotate nel builder rete e virgola finale nel builder USB. Non sono state eseguite fixture né QEMU. |

| 2026-12-26 (ora UTC non registrata) | Avviato l'inventario dei comandi esterni con la prima tranche di cinque invocazioni in `modules/device/nvme.sh` (`date`, `cut`, due `head`, `tr`) usate per generare il seriale NVMe. Registrati contesto, stdin/stdout, privilegi, exit handling ed effetti. Il registro è ancora parziale e non rappresenta il censimento di tutti i comandi della repository. |

| 2026-12-26 (ora UTC non registrata) | Verifica strutturale dopo gli aggiornamenti: `functions.csv` 110 record/18 colonne, `globals.csv` 164 record/14 colonne, `external-commands.csv` 5 record/18 colonne; nessuna riga con numero colonne errato. Verificata anche l'assenza di sequenze letterali `\n` residue in piano e TRACE. HEAD al controllo: `5173f574a1127ae5cd989ba1fae4c7b00688e2b2`. I test applicativi restano NOT_RUN; nessuna modifica al codice applicativo. |

| 2026-12-26 (ora UTC non registrata) | Rettificata DOC-007 dopo il confronto puntuale con `launch.sh`: l'ordine corretto è `setup_hugepages` → `prepare_qemu_arguments` → `setup_virtiofsd` → `setup_swtpm`. La precedente scheda aveva confuso composizione degli argomenti e startup dei servizi; corretta la scheda builder e registrata la contraddizione. Evidenza statica, nessun servizio/test eseguito. HEAD remoto consultato prima della modifica: `18e3ab6abb8382c94214e729958281afedcef1cf`. |

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica statica delle 11 funzioni di `modules/host_info.sh` e delle 7 funzioni di `modules/sw_support.sh`; aggiunti FUN-111–FUN-128 a `functions.csv`. Rilevati `HOST_INFO` come array associativo globale e tre variabili di iterazione senza `local` (`mod`, `exe`, `p`), aggiunte come VAR-165–VAR-168. Il rilevamento host legge `/proc`, `/sys`, `dmesg`, moduli e `/etc/os-release`; la verifica moduli può caricare `kvm`, `kvm_intel`/`kvm_amd` e, se VirtioFS è abilitato, `virtiofs`/`vhost` tramite `modprobe`. `verify_spice_client` richiede Remote Viewer major >= 8 e associazione GIO `spice+unix`. I test `test_environment_checks.sh` e `test_fix_permissions.sh` non coprono queste funzioni; nessun test eseguito. Nessuna procedura host eseguita. |

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica statica di `modules/misc.sh` e `modules/utils.sh`: aggiunti FUN-129–FUN-148 e VAR-169–VAR-175. Documentati cleanup conservativo QEMU, riparazioni interattive dei permessi, helper non chiamato con `chown -R` sul workspace, ridefinizioni dovute all'ordine di `source` e variabili implicite. Rilevata in `show_vm_info` una stringa di debug contenente credenziali RDP letterali d'esempio: non è verificato che siano operative, ma costituiscono un valore assimilabile a password esposto nei log. I test associati sono mock e restano NOT_RUN; nessuna procedura host eseguita e nessuna modifica applicativa. |

| 2026-12-26 (ora UTC non registrata) | Completata la prima review semantica statica di `tools.sh` e `tools_utils.sh`: aggiunti FUN-149–FUN-169. Registrate le variabili implicite del menu e degli helper come VAR-176–VAR-194. Distinti gli helper USB annidati da funzioni top-level; rilevati il rischio di riuso PID prima di SIGKILL, la riparazione USB che non verifica gli exit status e il commento `info mem` non implementato in `get_qemu_memory_info`. `tools.sh` è un entry point separato dal launcher; nessun hotplug, comando monitor o shutdown è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Completata la copertura nominale di `function-declarations-current.csv`: aggiunti FUN-170–FUN-173 per `die`, `run_timed_step`, `handle_existing_vm` e il builder inattivo `build_qemu_input_args`. `functions.csv` ora rappresenta tutte le 173 dichiarazioni; il call graph e la review semantica restano parziali. Aggiunte VAR-195 (`i` implicita in `handle_existing_vm`) e VAR-196 (`local_existing_vm_status` top-level). Nessun test eseguito. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 5 a 38 invocazioni statiche: aggiunte 33 righe per `host_info.sh`, `sw_support.sh` e `process_manager.sh`. Registrati privilegi, timeout QMP (4 secondi per operazione socket), input/output, gestione errori ed effetti. Le invocazioni sono censite per call site; comandi shell builtin e stringhe di installazione/commenti non sono inclusi. Stato `STATIC_REVIEW_REQUIRED`; non sono stati eseguiti comandi host o QMP. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 38 a 85 invocazioni statiche con 47 righe per `misc.sh` e `utils.sh`: inclusi controlli identità/gruppi, riparazioni permessi, cleanup, accesso ai device, `bc` e helper non chiamato `fix_kvm_perms`. I comandi privilegiati e le modifiche a device/workspace sono marcati; le invocazioni dell'helper inutilizzato restano censite ma non attive nel flusso standard. Nessuna procedura host eseguita. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 85 a 142 invocazioni statiche con 57 righe per `tools.sh` e `tools_utils.sh`: inclusi accesso al monitor HMP via `socat`, hotplug USB, permessi socket/device, diagnostica `/proc`, `remote-viewer`, comandi di formattazione e polling. Distinte le chiamate `kill` che possono risolversi nel builtin Bash o nell'eseguibile tramite `SUDO_CMD`. Nessun comando monitor, hotplug o terminazione è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 142 a 176 invocazioni statiche con 34 righe per `launch.sh`: inclusi loader Python, gestione PID file, directory/socket, timer e polling, log, Remote Viewer e invocazione dinamica del binario QEMU. L'avvio QEMU è marcato come effetto runtime primario; i comandi builtin Bash non sono censiti come eseguibili esterni. Nessun processo QEMU o client SPICE è stato avviato. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 176 a 230 invocazioni statiche con 54 righe per HugePages, VirtioFS, swtpm, CPU pinning e caricamento moduli device. Censiti lock `flock`, scritture `tee` sul contatore HugePages, startup/cleanup dei daemon, socket/PID file, permessi host, rilevamento CPU e `basename`. Distinti i binari daemon dai comandi ausiliari; nessun servizio o parametro kernel è stato modificato. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 230 a 266 invocazioni statiche con 36 righe per gli script autonomi `script_passtrough/*` e le utility GPU in `script-test/`. Censite letture PCI/driver, modifiche a GRUB, file modprobe/modules-load, backup/ripristino e rigenerazione initramfs/GRUB. Questi script non sono invocati dal launcher e possono alterare il boot host: sono stati soltanto letti, mai eseguiti. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 266 a 348 invocazioni statiche con 82 righe per `system-info.sh`, il vecchio `script-test/tools.sh` e i due prototipi `vm-virtiofsd-*`. Distinte diagnostica read-only e utility legacy che modificano permessi di firmware, workspace, socket e disco VM, inclusi permessi world-writable. Nessuno script è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Esteso `external-commands.csv` da 348 a 403 invocazioni statiche con 55 righe per `run_linux_suite.sh` e i test Bash. Distinti comandi del runner, mock, fixture temporanee, controlli Git e server QMP fittizio; le funzioni `sudo`, `id`, `readlink`/altre sostituite da mock nei test non sono state trattate come comandi host effettivi. Nessun test è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Completata la tranche dei comandi esterni in `modules/logging.sh`: aggiunte `dirname`, `mkdir` e `date` (EXT-404–EXT-406). `date` viene invocato per ogni messaggio di log; la creazione della directory log è un effetto filesystem. La scansione dei file Python di supporto non ha rilevato invocazioni a subprocessi/utility esterne; le occorrenze `os.path.dirname` e `self.env` sono API/nomi Python, non comandi. |

| 2026-12-26 (ora UTC non registrata) | Completata la scansione statica dei 49 file `.sh` e `.py` tracciati nel repository. `external-commands.csv` contiene 406 call site, con ID EXT-001–EXT-406 e 18 colonne; la copertura nominale dei file è completa, ma ogni record resta evidenza statica e non prova che il comando venga eseguito in ogni percorso o abbia successo. I comandi builtin Bash, le API Python standard e i token `id=` nelle stringhe QEMU sono esclusi. Nessun test o comando host è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Avviato l'inventario configurazione con 16 campi di `config/defaults.json` (CFG-001–CFG-016): versione, logging, QEMU, path runtime, suffissi e timeout. Registrati tipi, default, chiavi opzionali, consumatori ed effetti. Rilevato OBS-022: `config_version: true` può superare il confronto `!= 1` per l'uguaglianza Python bool/int; nessun test negativo è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Esteso `configuration.csv` da 16 a 49 parametri con 33 fallback Bash di `fallback_config.sh`: identità/OS/workspace, CPU/memoria, display, VirtIOFS, HugePages, SPICE, swtpm e argomenti QEMU. Registrati default, espressioni legacy, consumatori ed effetti host/QEMU. Rilevato OBS-023: il nome VM viene sanitizzato sostituendo solo gli spazi prima di essere usato nei path runtime. I file `.conf` non sono stati eseguiti. |

| 2026-12-26 (ora UTC non registrata) | Esteso `configuration.csv` da 49 a 57 parametri con otto campi presenti nei profili (`STORAGE_PATH`, ISO/log paths, boot menu, Remote Viewer, SPICE socket, Hyper-V features e script logging). Aggiornati i record esistenti con override Ubuntu/Windows e aggiunta tabella comparativa dei profili. Rilevato OBS-024 sui path assoluti e sul diverso calcolo del socket SPICE. File `.conf` letti come testo, mai eseguiti. |

| 2026-12-26 (ora UTC non registrata) | Completato il primo inventario dei valori `VM_DEVICE_REQUESTED`: aggiunti CFG-058/059 per gli array Ubuntu e Windows. Ricostruita la catena `build_vmconfig` → `parse_and_register_config` → `VM_CONFIG` → `build_vmdevices` → dispatch QEMU. Registrati default/profile/override, tipi e chiavi supportati, e il limite del parsing per spazi senza quoting (OBS-025). Le configurazioni sono state lette, non eseguite. |

| 2026-12-26 (ora UTC non registrata) | Ripulito `current-configuration-model.md`: rimossa una seconda copia contraddittoria della sezione parser (la prima descrizione, che qualifica `key` come context-dependent per lo scope dinamico Bash, è quella conservata); riordinata la sezione fallback e aggiunta la tokenizzazione di `VM_PARAMS_EXTRA`. Aggiornato DOC-006 e aggiunto DOC-008 per il controllo non strict di `config_version`. |

| 2026-12-26 (ora UTC non registrata) | Confrontata la sezione Logging globale di `docs/operations.md` con fallback e launcher. Aggiunto DOC-009/OBS-026: disabilitare `QEMU_LOG_ENABLED` rimuove `-D/-d` e i log persistenti, ma non la cattura temporanea stdout/stderr usata per diagnosticare errori. Precisata anche la condizione globale `LOG_ENABLED != true`. Il documento legacy non è stato modificato. |

| 2026-12-26 (ora UTC non registrata) | Aggiornati i documenti correnti host/lifecycle dopo la scansione: i 406 call site sono ora indicati come inventario statico da sottoporre a review semantica; classificati gli script diagnostici residui; esplicitata la differenza tra log QEMU persistente e cattura temporanea stdout/stderr in entrambe le modalità foreground/daemon. |

| 2026-12-26 (ora UTC non registrata) | Confrontate staticamente le quattro guide QEMU legacy con i builder correnti. Creato `qemu-guides-review.md`; aggiunti DOC-010–DOC-012 per differenze NVMe, esempio `-object`/qcow2 e opzioni `-drive` non esposte. Nessuna versione QEMU target è dichiarata; sintassi/default restano UNVERIFIED e nessun comando QEMU è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Completata la prima classificazione dei documenti legacy; creato `findings/legacy-document-review.md` con categorie, esiti preliminari e gate di migrazione. Confermato che `docs.old/` non esiste e nessun file è stato spostato. Aggiunto DOC-013 per la scheda lifecycle basata sulla baseline storica `9d5945a`. |

| 2026-12-26 (ora UTC non registrata) | Verificati i target file dei link Markdown nei 71 documenti sotto `docs/`: zero destinazioni relative mancanti. Il controllo non ha validato anchor, link HTML o reference-style link; la verifica completa va ripetuta dopo la migrazione. `docs.old/` risulta ancora assente e nessun file è stato spostato. |

| 2026-12-26 (ora UTC non registrata) | Riallineato il piano operativo ai registri effettivi: 173 funzioni, 196 righe globals, 26 dipendenze, 29 side effects, 8 record test (tutti NOT_RUN), 59 parametri configurazione e 406 call site esterni. Le fasi non concluse restano esplicitamente aperte; nessun test è stato eseguito. |

| 2026-12-26 (ora UTC non registrata) | Completata la ricerca dei chiamanti per le 12 funzioni marcate `CALLERS_UNVERIFIED`, con scansione dei 49 file `.sh`/`.py`: risolti i caller di `process_manager_read_cmdline`, `_log` e dei quattro getter OS; sei predicate `host_info` non hanno caller diretto nel codice tracciato e restano parziali per possibili usi dinamici/esterni. Aggiornati `functions.csv` e la distribuzione degli stati. |

| 2026-12-26 (ora UTC non registrata) | Aggiornata la mappa runtime con gli esiti della scansione caller: quattro getter OS usati da `show_vm_info`, sei predicate host_info senza caller diretto trovato. Registrato OBS-027; nessuna funzione rimossa o modificata. |

| 2026-12-26 (ora UTC non registrata) | Aggiunto DOC-014: l'indice generale sovrastima l'uso effettivo delle opzioni elencate nelle guide QEMU; il confronto statico mostra che alcuni esempi non sono generati dai builder e molti parametri non sono esposti. Nessuna guida legacy modificata. |

| 2026-12-26 (ora UTC non registrata) | Completata la review statica dei 29 record `side-effects.csv`: aggiornato lo stato a `STATIC_REVIEWED` e precisati i casi di cleanup non reversibile (HugePages directory, VirtIOFS shared path, moduli kernel) e il socket SPICE incluso nella pulizia QEMU. Nessuna operazione host è stata eseguita; rollback e race restano da verificare dinamicamente. |

| 2026-12-26 (ora UTC non registrata) | Completata una prima mappatura readers/writers per `VM_CONFIG`, `VM_DEVICES` e sette globali HugePages; aggiornati scope/lifetime e stati in `globals.csv`. Registrato OBS-028. Il resto delle 196 voci mantiene lo stato precedente; lettori/scrittori non sono ancora completi. |

| 2026-12-26 (ora UTC non registrata) | Analizzati i 406 call site esterni per frequenza e contesto; creato `external-command-review.md`. Chiarito che le etichette HOST_MUTATING/STANDALONE/TEST_HARNESS descrivono la provenienza del call site, non il singolo comando. Dipendenze di pacchetto, fallback ed exit handling restano da verificare; nessun comando eseguito. |

| 2026-12-26 (ora UTC non registrata) | Creato lo snapshot `docs.old/` al commit `4d07e5c`: 81 file copiati (73 Markdown, 8 CSV), confronto SHA 81/81 identico rispetto a `docs/`. La root `docs/` è stata lasciata intatta per consentire la ricostruzione progressiva; nessuna eliminazione o modifica applicativa. |

| 2026-12-26 (ora UTC non registrata) | Review estesa a tutti i 136 file versionati e riconciliati gli indici: corretto il duplicato OBS-013 (la nota sull'ordine servizi è ora OBS-029), aggiunti OBS-030–OBS-035 per schema device, porte SATA, test zombie, propagazione errori builder, logging VirtIOFS e artefatto `qemu_args.txt`. Aggiunto EFF-030 e aggiornati inventario effetti, scheda host e comportamento operativo. Corretto il commit sorgente errato in VAR-164. Nessun sorgente applicativo modificato e test non eseguiti. |

| 2026-12-26 (ora UTC non registrata) | Aggiornata DOC-014 dopo la revisione dell'indice: `docs/README.md` attivo ora distingue le note QEMU dalle opzioni esposte e rimanda alla review comparativa; la snapshot `docs.old/README.md` conserva la formulazione storica. Le guide restano non certificate per versione (DOC-010–DOC-012). |

## Risultato finale

`Non concluso`.

## Riferimenti

- [Indice documentazione corrente](../../README.md)
- [Standard comuni correnti](../../standards.md)
- [Audit corrente](../README.md)
- [Piano audit corrente](../plan.md)
- [Mappa sorgenti storica](../source-map.md)
- [Mappa sorgenti corrente](../source-map-current.md)
- [Mappa moduli runtime](../modules/runtime-modules-current.md)
- [Modello configurazione runtime](../config/current-configuration-model.md)
- [Effetti host e rischi operativi](../host-effects-current.md)
- [Modello builder device](../modules/device-builders-current.md)
- [Builder QEMU di supporto](../modules/qemu-support-builders-current.md)
- [Strumenti runtime](../tools/tools-runtime-current.md)
- [Dichiarazioni funzioni correnti](../inventories/function-declarations-current.csv)
- [Inventario funzioni analizzate](../inventories/functions.csv)
- [Builder QEMU](../../../modules/qemu_arguments.sh)
- [Gestione dispositivi VM](../../../modules/vm_device.sh)
- [Osservazioni strutturali codice](../findings/code-observations.md)
- [Lifecycle runtime corrente](../entrypoint/runtime-lifecycle-current.md)
- [Trace di audit Bash](TRACE-002-audit-bash.md)
- [Trace di standardizzazione](TRACE-004-documentation-standards.md)
- [Suite di test](../../../tests/run_linux_suite.sh)
- [Process manager](../../../modules/process_manager.sh)
- [Launcher](../../../launch.sh)
- [Specifiche architetturali target](../../architecture/README.md)
- [Registro discrepanze](../findings/discrepancies.md)
- [Comportamento operativo corrente](../operations-current.md)
