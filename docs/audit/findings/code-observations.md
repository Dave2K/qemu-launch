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

Aggiornamento: la review semantica successiva ha completato la prima classificazione statica di input/output, chiamate note, mutazioni ed error behavior per queste 20 funzioni; i chiamanti restano parziali e i test del parser non sono stati eseguiti. Vedere OBS-011 e il dettaglio nel modello di configurazione. La catalogazione non esegue né interpreta le configurazioni Bash.

**Azione suggerita:** analizzare puntualmente `modules/vm_device.sh` e poi i builder device, verificando i chiamanti sull'intero branch.

## OBS-009 — Gestione dispositivi e costruzione argomenti QEMU

Sono state catalogate 53 dichiarazioni: 28 funzioni in `modules/vm_device.sh`, 22 funzioni nei sette moduli `modules/device/*.sh` e 3 funzioni in `modules/qemu_arguments.sh`. Il catalogo riporta gli intervalli di riga e le chiamate dirette rilevate nel sottoinsieme analizzato.

La review statica di `build_qemu_device_args` mostra un dispatch per tipo di dispositivo verso builder specifici; `prepare_qemu_arguments` invoca una sequenza di builder e compone l'array degli argomenti. Questa osservazione descrive il flusso nel codice, non dimostra che QEMU accetti gli argomenti risultanti.

I chiamanti esterni non sono stati cercati in modo esaustivo su tutti i file. Input/output completi, globali, effetti collaterali e gestione errori sono ancora da verificare; i relativi campi restano `UNVERIFIED`.

**Azione suggerita:** completare la review semantica di questi record e poi analizzare i builder non ancora coperti (grafica, audio, hugepages, share, CPU pinning e TPM).

## OBS-010 — Builder QEMU di supporto e servizi associati

La review statica ha ricostruito la sequenza dei builder globali in `prepare_qemu_arguments()` e il comportamento dei moduli grafica, audio, HugePages, CPU pinning, VirtioFS e TPM. La scheda [Builder QEMU di supporto](../modules/qemu-support-builders-current.md) riporta i flussi e gli effetti host osservati.

Elementi da non perdere nella documentazione canonica:

- l'audio usa un socket PulseAudio letterale sotto `/run/user/1000/`;
- il builder grafico accetta un override tokenizzato per spazi e applica fallback distinti per OS/display;
- HugePages modifica il contatore kernel globale `nr_hugepages`, con lock cooperativo del launcher;
- l'algoritmo CPU pinning usa iterazioni su array associativi senza ordinamento esplicito;
- VirtioFS viene avviato con `--sandbox=none` e `--seccomp=log`, oltre a modificare directory condivisa e socket;
- swtpm gestisce un processo daemon, directory di stato, socket e PID file.

Questi sono rilievi statici, non esiti di test. Non è stata verificata la compatibilità delle opzioni QEMU né avviato alcun servizio.

**Azione suggerita:** fissare le versioni target e costruire test isolati degli array; approfondire concorrenza HugePages, determinismo CPU pinning e profilo di sicurezza VirtioFS. Nessuna correzione applicativa è autorizzata o applicata.


## OBS-011 — Variabili globali implicite nel parser VM

La review semantica di `modules/vm_config.sh` ha rilevato variabili di iterazione non dichiarate `local`:

| Variabile | Funzioni | Evidenza | Effetto |
|---|---|---|---|
| `item` | `array_contains` | `for item in ...` | scrittura nello scope globale della shell |
| `key` | `get_config_count`, `register_params_from_profile` | `for key in ...` | scrittura nello scope dinamico del chiamante; globale se non esiste un `key` locale visibile |
| `param` | `parse_and_register_config` | `for param in ...` | scrittura nello scope globale della shell |
| `index_requested` | `build_vmconfig` | variabile del ciclo aritmetico | scrittura nello scope globale della shell |

Le scritture sono state aggiunte a `globals.csv` come VAR-142–VAR-145 e ai campi `globals_written` delle funzioni interessate. Precisazione: `key` è context-dependent per lo scope dinamico Bash; nel normale percorso parser → add_config/get_config_count e parser → register_params_from_profile può essere associata al `key` locale di `parse_and_register_config`, mentre una chiamata senza tale variabile può creare/aggiornare il globale. Questo è un effetto collaterale statico; non è stato dimostrato un conflitto concreto con altri call site. Le variabili possono essere sovrascritte da invocazioni successive o interferire con altri moduli che riutilizzino gli stessi nomi.

La stessa review ha rilevato che `has_id` viene assegnata ma mai letta, che l'ID device è quindi facoltativo nel parser e che `get_config_count() + 1` presuppone indici contigui. Il profilo `default` viene applicato prima del profilo specifico e degli override espliciti; le scritture successive prevalgono.

**Azione suggerita:** valutare una correzione di scope delle variabili e aggiungere test unitari per indici non contigui, chiavi duplicate e ID omesso. Nessuna modifica applicativa è stata effettuata.


## OBS-012 — Scope globale e ordine non deterministico nella gestione device

La review statica delle 28 funzioni di `modules/vm_device.sh` ha rilevato ulteriori variabili di iterazione/assegnazione senza dichiarazione locale:

- `module` in `load_device_modules`;
- `key` in `get_device_count`, `get_device_count_by_type` e nel primo ciclo di `find_devices_by_params`;
- `index_config` e `device_type` in `build_vmdevices`;
- `index` e `param` in `find_devices_by_params`;
- `param` in `get_qemu_params` e `transfer_params_from_config_to_device`.

Le scritture sono state collegate alle funzioni e registrate in `globals.csv` (VAR-143–VAR-149; VAR-143/144 includono anche i writer individuati in `vm_config.sh`). Per `key` e `param` lo scope effettivo può dipendere dalle variabili locali visibili lungo la catena di chiamata Bash.

Altri comportamenti statici rilevanti:

- `load_device_modules` carica con `source` tutti i file `modules/device/*.sh` trovati dal glob;
- `build_vmdevices` trasforma `VM_CONFIG` in `VM_DEVICES` e instrada ogni tipo verso il relativo attach builder;
- `generate_device_id` restituisce `tipo_conteggio`; l'indice e il prefisso locale non contribuiscono al valore generato;
- `get_device_count` e `add_device` assumono indici sequenziali/contigui;
- `find_devices_by_params` e `get_qemu_params` iterano array associativi: l'ordine degli indici/parametri emessi non è garantito;
- `transfer_params_from_config_to_device` copia solo valori non vuoti.

La ricerca nei sette file `modules/device/*.sh` non ha trovato call site eseguibili per `find_devices_by_params`, `generate_iothread_id` e `generate_usb_id`; per `find_devices_by_params` compare soltanto un esempio commentato. I chiamanti in altri file non sono ancora esclusi da una ricerca repository-wide. Non sono stati identificati test diretti del parser/build pipeline device nella suite `tests/`; i test esistenti non provano la correttezza degli array QEMU generati.

**Azione suggerita:** valutare la localizzazione esplicita degli iteratori, aggiungere test unitari per ID e indici non contigui e definire se l'ordine dei parametri deve essere deterministico. Nessuna modifica applicativa è stata effettuata.


## OBS-013 — Builder device: grouping controller e stato implicito

La review statica dei 22 builder nei sette file `modules/device/*.sh` ha evidenziato:

- `SCSI_CONTROLLER_ALLOCATIONS` raggruppa per tipo/profilo/queues, mentre l'IOThread è deciso separatamente; `iothread` non fa parte dell'ID controller. Due device con la stessa chiave ma impostazioni IOThread differenti possono quindi riutilizzare il controller creato dal primo device.
- `VIRTIO_CONTROLLER_ALLOCATIONS` raggruppa per tipo/profilo/aio, mentre la creazione IOThread è decisa separatamente; `iothread` non fa parte dell'ID. Anche qui il primo device può determinare lo stato condiviso riutilizzato dagli altri.
- `generate_controller_usb_id` legge il tipo device ma genera l'ID dal driver; il raggruppamento avviene quindi per driver.
- `generate_controller_sata_id` e `generate_controller_nvme_id` includono nel loro ID solo i parametri selezionati dal codice; non sono identificatori derivati da ogni opzione di configurazione.
- `qemu_network_attach_device` inserisce alcune espansioni non quotate nell'array Bash; `qemu_usb_attach_device` aggiunge sempre la virgola dopo l'interfaccia, anche quando la stringa degli argomenti opzionali è vuota.
- `qemu_scsi_attach_device` assegna `iothread_id` senza `local`; `nvme_allocate_namespace_id` usa il contatore `i` senza `local`; `sata_attach_device` usa `port` senza `local`. Sono state aggiunte VAR-162–VAR-164 in `globals.csv`.
- I moduli dichiarano 12 mappe associative globali per allocazioni e deduplicazione dei controller/IOThread (VAR-150–VAR-161).

Questi sono rischi e possibili incoerenze dedotti staticamente: non sono stati riprodotti con fixture né dimostrati su una VM reale. In particolare, la condivisione di controller con configurazioni discordanti richiede test mirati prima di essere classificata come difetto confermato.

**Azione suggerita:** creare fixture con due device dello stesso gruppo e opzioni IOThread differenti; verificare la generazione degli argomenti, la gestione dei controller e la validità dei token prodotti. Nessuna modifica applicativa è stata effettuata.

## OBS-029 — Ordine effettivo tra composizione argomenti e avvio servizi ausiliari

La sequenza statica in `launch.sh` è: `setup_hugepages` → `prepare_qemu_arguments` → `setup_virtiofsd` → `setup_swtpm`. I builder VirtioFS e TPM aggiungono quindi gli argomenti all'array prima che i rispettivi processi ausiliari siano avviati.

Una precedente versione della scheda dei builder riportava erroneamente l'avvio di VirtioFS e TPM prima di `prepare_qemu_arguments`. La scheda è stata corretta e la discrepanza è registrata come DOC-007. La sequenza è evidenza statica del sorgente; non sono stati avviati servizi né eseguiti test.

**Implicazione documentale:** descrivere separatamente la fase di costruzione della command line e la fase di startup dei servizi; non dedurre la disponibilità dei socket dalla sola presenza degli argomenti QEMU.


## OBS-014 — Cleanup, riparazione permessi e scope implicito nei moduli comuni

La review statica di `modules/misc.sh` e `modules/utils.sh` ha aggiunto FUN-129–FUN-148 e VAR-169–VAR-175.

- `cleanup_all` invia SIGTERM solo dopo aver verificato l'identità QEMU; in caso di identità incerta o processo ancora attivo conserva PID e risorse. Se `SCRIPT_PRE_QEMU_CLEANUP` è true, può rilasciare HugePages, terminare virtiofsd/swtpm e rimuovere socket.
- `check_environment` e `fix_permissions` sono interattive e possono modificare gruppi/permessi host tramite sudo. `fix_environment_perms` è non interattiva e ha un test mock, ma non risulta chiamata nel flusso launcher.
- `modules/utils.sh:fix_kvm_perms` non ha chiamanti individuati; se invocata modifica KVM, HugePages e workspace, incluso un `chown -R`. I comandi non sono verificati in modo uniforme e la funzione non propaga in modo affidabile gli errori.
- Cinque helper sono duplicati tra `misc.sh` e `utils.sh`. Nel caricamento del launcher, `utils.sh` è successivo e ridefinisce i simboli globali; le implementazioni rilevate sono equivalenti.
- Sono state rilevate variabili di iterazione senza `local` (`attempt`, `answer`, `key`, `line`, `dtype`, `arg`, `current_prefix`), registrate come VAR-169–VAR-175.
- `show_vm_info` contiene una stringa di debug con credenziali RDP letterali d'esempio; non è stato verificato che siano credenziali operative. La stringa espone comunque un valore assimilabile a password nei log di debug e va trattata come rilievo di sicurezza da valutare separatamente.

Questa è review statica; TST-001, TST-003 e TST-005 sono associazioni di test mock/statiche e restano NOT_RUN. Nessuna correzione applicativa o procedura host è stata eseguita.

**Azione suggerita:** valutare separatamente la rimozione delle duplicazioni, la localizzazione delle variabili, la gestione degli errori di `fix_kvm_perms` e la rimozione di credenziali letterali dal log. Nessuna di queste correzioni è stata applicata.


## OBS-015 — Terminazione SIGKILL senza nuova verifica d'identità

In `tools.sh:terminate_qemu`, `check_qemu_pid` verifica inizialmente l'identità del processo. Dopo SIGTERM, il codice attende usando `kill -0` sul PID; se il PID risulta ancora presente, può chiedere conferma e inviare SIGKILL senza richiamare `qemu_process_matches_vm`.

**Valutazione:** tra il controllo iniziale e SIGKILL esiste una finestra di race: se QEMU termina e il PID viene riutilizzato, `kill -0` non dimostra che il processo ancora presente sia la VM attesa. Il rischio è statico e non è stata dimostrata una riutilizzazione concreta del PID.

**Azione suggerita:** prima di un eventuale SIGKILL, ripetere la verifica d'identità con il process manager e interrompere se l'esito è incerto. Nessuna modifica applicativa applicata.

## OBS-016 — Riparazione USB annidata con successo non verificato

`fix_usb_device_permissions` è definita dentro `handle_usb_select` e viene resa disponibile quando viene selezionato un dispositivo host. Esegue `chown`, `chmod` e `udevadm trigger`, ma non controlla i relativi exit status e termina con `return 0`. `usb_hotplug_with_retry` ignora inoltre il risultato della riparazione prima del secondo tentativo.

**Valutazione:** il messaggio di successo può essere prodotto anche se la correzione dei permessi o il trigger udev falliscono. Le due funzioni sono helper annidati, non API top-level sempre disponibili.

**Azione suggerita:** verificare ogni comando e propagare il fallimento prima del retry. Nessuna modifica applicativa applicata.

## OBS-017 — Commento memoria non corrispondente al comando eseguito

Il commento di `get_qemu_memory_info` dichiara una lettura di `info balloon` o un fallback `info mem`; il corpo invoca soltanto `qemu_monitor_cmd "info balloon"` e stampa `No balloon info available` se non riceve output.

**Valutazione:** il fallback `info mem` non è implementato nel codice corrente. Correggere la descrizione canonica; non dedurre che la funzione recuperi memoria in assenza del balloon.

## OBS-018 — Ambito degli strumenti QEMU

`tools.sh` è un entry point separato dal launcher: carica i default, richiede `-c`, carica la configurazione VM e il process manager, quindi avvia il menu. Le funzioni di diagnostica interrogano il monitor HMP via `socat`; `guest_shutdown` usa QMP per system_powerdown/query-status/quit e non forza la terminazione, mentre `terminate_qemu` usa segnali. Il menu USB invia HMP `device_add`/`device_del` e può modificare permessi host.

La review è statica. Non sono stati eseguiti hotplug USB, comandi monitor, shutdown o terminazioni QEMU.


## OBS-019 — Catalogo completo delle dichiarazioni e builder input inattivo

Le 173 dichiarazioni elencate in `function-declarations-current.csv` sono ora rappresentate in `functions.csv`. Questo completa la copertura nominale del catalogo, non il call graph: chiamanti e chiamate restano parziali, alcuni campi sono `UNVERIFIED`, e le funzioni annidate o inattive vanno distinte dalle API top-level.

`launch.sh:handle_existing_vm` gestisce PID file, ricerca processi, residui runtime, stato guest QMP, Remote Viewer e arresto controllato. Restituisce 0 (scelta gestita), 1 (nessuna VM attiva; avvio consentito) o 2 (stato non sicuro). Usa la variabile di iterazione globale `i`, registrata in VAR-195. Il dispatcher top-level memorizza il risultato in `local_existing_vm_status` (VAR-196).

`modules/input.sh:build_qemu_input_args` è stato catalogato come `STATIC_DECLARED_NOT_ACTIVE`: il file non viene caricato dal launcher e il builder non compare in `qemu_builders`. Il codice descrive un possibile set di dispositivi input, non una funzionalità attiva.

**Limite:** il completamento dei 173 record non dimostra che tutte le funzioni siano raggiungibili né che ogni relazione di chiamata sia stata trovata.


## OBS-020 — Script autonomi di passthrough e configurazione GPU

Gli script `script_passtrough/imposta-passthrough.sh`, `ripristina-normale.sh`, `script-test/fix_hdmi_nvidia_only.sh` e `restore_original_gpu_config.sh` sono utility standalone, non chiamate dal launcher. Le invocazioni censite includono modifiche a `/etc/default/grub`, `/etc/modprobe.d/`, `/etc/modules-load.d/`, cancellazioni di configurazione e rigenerazione di initramfs/GRUB.

**Vincolo operativo:** nessuno di questi script è stato eseguito. Non costituiscono una procedura verificata o sicura da seguire; richiedono audit dedicato, backup/rollback verificati e valutazione della distribuzione prima di qualunque eventuale uso.


## OBS-021 — Prototipi VirtioFS legacy con permessi host eccessivi

Gli script standalone `script-test/vm-virtiofsd-boot.sh` e `vm-virtiofsd-win.sh` non sono chiamati dal launcher corrente. Le invocazioni censite includono `chmod 1777` sulla directory condivisa, `chmod a+rwx` sul socket, permessi estesi su OVMF e, nello script Windows, sul disco VM. Queste scelte espongono file/socket a utenti locali oltre quanto previsto dal flusso corrente di `modules/virtiofs.sh`.

**Valutazione:** sono prototipi legacy e non devono essere trattati come procedure operative correnti. Nessuno script è stato eseguito; nessun permesso host è stato modificato.


## OBS-022 — Validazione parziale del loader JSON

`config/load_defaults.py` valida le chiavi presenti, i tipi esatti dei valori, le stringhe non vuote e i timeout interi positivi. Non richiede però che ogni chiave dello schema sia presente: le omissioni producono nessuna assegnazione e vengono eventualmente completate da `fallback_config.sh`.

Il controllo `data.get("config_version") != 1` non verifica il tipo del valore. In Python `True == 1`; quindi `"config_version": true` supera il controllo attuale, pur non essendo un intero JSON esplicito. È un limite statico non coperto da `test_defaults.sh`.

Il loader non verifica esistenza/writability dei percorsi né esistenza del binario QEMU; il binario viene controllato più avanti da `verify_dependencies()`. I valori stringa sono quotati con `shlex.quote` prima di essere applicati dal launcher tramite `eval`.

**Azione suggerita:** validare `config_version` con `type(value) is int` e testare versioni, tipi, chiavi sconosciute/omesse, stringhe vuote e timeout non positivi. Nessuna modifica applicativa applicata.


## OBS-023 — Sanitizzazione incompleta del nome VM nei path runtime

`modules/fallback_config.sh` deriva `VM_NAME_SANITIZED` sostituendo soltanto gli spazi con underscore. Il valore viene poi incorporato nei path di PID file, socket e log. Non risultano rimossi slash, segmenti `..` o altri caratteri di separazione.

**Valutazione:** il file VM è codice Bash fidato, ma se `VM_NAME` proviene da input non fidato o viene riutilizzato da un front-end, il nome può alterare i path runtime attesi. Non è stato dimostrato un exploit e non sono stati creati file.

**Azione suggerita:** definire e testare un alfabeto ammesso per VM_NAME oppure derivare i path da un identificatore sicuro indipendente dal nome visualizzato. Nessuna modifica applicativa applicata.


## OBS-024 — Profili VM dipendenti dall'ambiente host

`ubuntu.conf` e `windows.conf` definiscono path assoluti per workspace, storage, ISO e binario QEMU. I due profili usano inoltre strategie diverse per il socket SPICE: il profilo Ubuntu fissa un percorso con UID runtime esplicito, mentre Windows usa `XDG_RUNTIME_DIR` con fallback derivato dall'UID corrente.

**Valutazione:** i file sono profili locali dell'autore, non esempi portabili. Il percorso SPICE fisso può non corrispondere all'utente che avvia il launcher; i path assoluti possono non esistere su altri host. Non sono stati eseguiti.

**Azione suggerita:** separare i path locali dai profili versionati e derivare i socket da `XDG_RUNTIME_DIR` in modo uniforme. Nessuna modifica applicativa applicata.


## OBS-025 — Parser device non quote-aware e senza schema dei valori

`parse_and_register_config()` divide ogni stringa device con `IFS=' ' read -ra`. Il parser riconosce `type`, `profile`, `id` e chiavi supportate; valida presenza/tipo del device, appartenenza del profilo e appartenenza delle chiavi. Non interpreta quoting o escape degli spazi e non valida tipo/range dei valori. I parametri obbligatori vengono verificati più avanti dai builder tramite `get_config_param()`.

**Valutazione:** path o valori contenenti spazi vengono frammentati in token distinti e possono essere rifiutati come chiavi sconosciute o interpretati in modo errato. La variabile `has_id` viene impostata ma non utilizzata per una validazione successiva.

**Azione suggerita:** definire un formato strutturato o un parser quote-aware e uno schema per i valori obbligatori/opzionali. Nessuna modifica applicativa applicata.


## OBS-026 — Logging QEMU disabilitato non elimina la cattura temporanea

Quando `QEMU_LOG_ENABLED` non è `true`, `prepare_qemu_arguments()` non aggiunge `-D` e `-d`. Tuttavia `launch.sh` crea comunque un file temporaneo con `mktemp` e redirige stdout/stderr di QEMU su quel file per poter mostrare gli errori. Nei percorsi di successo il file viene rimosso; in caso di errore viene mostrato e poi rimosso nei rami gestiti.

**Implicazione documentale:** distinguere il log QEMU persistente dalla cattura temporanea dell'output. La frase in `docs/operations.md` che parla di redirezione disabilitata è troppo ampia. Nessun QEMU è stato avviato.


## OBS-027 — Predicate host_info senza caller diretto rilevato

La ricerca dei riferimenti nei 49 file `.sh`/`.py` tracciati non ha trovato call site diretti per `is_cpu_virtualization_supported`, `is_iommu_enabled`, `is_iommu_groups_present`, `is_kvm_loaded`, `is_vfio_loaded` e `is_os_supported`. I getter `get_os_name`, `get_os_version`, `get_os_family` e `get_os_codename` sono invece chiamati da `show_vm_info()` in `modules/misc.sh`.

**Valutazione:** le sei predicate risultano dichiarate ma non direttamente utilizzate dal codice tracciato; non si esclude uso dinamico, esterno o futuro. Non rimuovere né modificare funzioni durante l'audit.


## OBS-028 — Stato globale condiviso tra parsing device e lifecycle HugePages

`VM_CONFIG` e `VM_DEVICES` sono array associativi globali, inizializzati in `fallback_config.sh` e popolati dalle pipeline `build_vmconfig()`/`build_vmdevices()`. Le funzioni `set_config_param()` e `set_device_param()` scrivono nello stato globale; getter e builder lo leggono. Il lifetime coincide con il processo shell del launcher.

Lo stato HugePages (`HUGEPAGES_PAGES_ALLOCATED`, `HUGEPAGES_PAGES_RESERVED`, `HUGEPAGES_ALLOCATION_SUCCESS`) è scritto da `setup_hugepages()` e aggiornato da `cleanup_hugepages()`; `prepare_qemu_arguments()` usa il flag di successo per decidere gli argomenti QEMU. Non è stato eseguito alcun test o accesso a `/proc/sys/vm/nr_hugepages`.


## OBS-030 — Schema dei device richiesti non allineato ai builder

In `modules/fallback_config.sh`, `VM_DEVICE_TYPES_SUPPORTED` include nomi non definiti (`DEVICE_TYPE_MEDIACDROM_NAME`, `DEVICE_TYPE_MEDIADISK_NAME`, `DEVICE_TYPE_IDE_NAME`) e tipi interni (`controller`, `namespace`, `iothread`). `device_type_is_supported()` usa questo array per validare le richieste utente, ma `build_vmdevices()` non ha dispatch per i tre tipi interni: una richiesta esplicita può superare la prima validazione e fallire nella fase successiva. Le espansioni delle costanti non definite producono inoltre elementi vuoti nell'array.

La lista `VM_DEVICE_PARAMS_SUPPORTED` non comprende `interface`, `bus`, `multi-queue` e `vectors`, benché i builder e i profili usino tali chiavi. I valori forniti dai profili sono applicati dopo il controllo delle chiavi; gli override espliciti dell'utente possono invece essere rifiutati come parametri non supportati.

**Azione suggerita:** separare i tipi ammessi in `VM_DEVICE_REQUESTED` dai tipi sintetici interni e allineare la allow-list dei parametri ai consumer effettivi. Aggiungere test positivi/negativi per ogni tipo e parametro. Nessuna modifica applicativa applicata.

## OBS-031 — Esaurimento delle porte SATA non rilevato nel ramo automatico

In `modules/device/sata.sh:sata_attach_device()`, il valore iniziale `{auto}` viene sostituito soltanto quando il ciclo trova una porta libera. Se tutte le porte sono occupate, la variabile resta `{auto}`; il controllo successivo cerca una stringa vuota e quindi non rileva l'esaurimento. Il valore sentinella può essere memorizzato come porta e produrre un argomento QEMU non valido.

**Azione suggerita:** rappresentare separatamente l'esito dell'allocazione, rifiutare l'assenza di una porta e testare capacità piena, capacità disponibile e porta esplicita duplicata. Nessun test è stato eseguito.

## OBS-032 — Caso zombie del test process manager non esercita il percorso previsto

In `tests/test_process_manager.sh`, il caso descritto come verifica di un processo zombie invoca `qemu_process_matches_vm "$"` invece di usare il PID mock `$TEST_PID`. Il valore passato non è numerico e il controllo termina prima di arrivare alla lettura di `/proc/<pid>/stat`; il caso può quindi passare senza esercitare `process_is_zombie()`.

**Conseguenza:** l'affermazione che il test copra il riconoscimento di un processo zombie è eccessiva. Il test è classificato NOT_RUN e, anche dopo l'esecuzione, quel caso andrà corretto prima di considerare coperto il ramo zombie. Nessun test è stato eseguito.

## OBS-033 — Il wrapper dei builder non propaga il codice di uscita

`modules/qemu_arguments.sh:add_qemu_args_by_builder()` invoca la funzione builder senza controllarne il codice di uscita e prosegue con l'append dell'array temporaneo. Il launcher non abilita globalmente `errexit`; di conseguenza un builder che restituisce un errore senza terminare il processo può essere mascherato dal successivo comando di append, e `prepare_qemu_arguments()` può apparire riuscita.

**Azione suggerita:** propagare esplicitamente lo status del builder e aggiungere un test con builder mock che restituisce un codice non-zero. Nessuna modifica applicativa applicata.

## OBS-034 — Path del log VirtIOFS definito ma non collegato al daemon

`modules/fallback_config.sh` definisce `VIRTIOFSD_LOG_PATHFILE`, ma `setup_virtiofsd()` non passa un'opzione `--log-file` al processo. stdout e stderr del daemon vengono rediretti a `/dev/null`; il path configurato viene soltanto riportato in un messaggio `log_debug`. La destinazione effettiva dell'eventuale logging interno non è dimostrata dalla lettura statica.

**Azione suggerita:** decidere se il logging deve essere disabilitato, inviato a un file o gestito dal journal; allineare configurazione, comando e documentazione e aggiungere un test del percorso scelto. Nessuna modifica applicativa applicata.

## OBS-035 — File qemu_args.txt persistente non censito nell'inventario effetti

`launch.sh` scrive ogni avvio l'intero array di argomenti in `${SCRIPT_PATH}/qemu_args.txt`. Il file è ignorato da Git tramite `.gitignore`, ma il launcher non lo rimuove né ne limita la persistenza; una nuova esecuzione lo sovrascrive. Avvii concorrenti dalla stessa directory possono sovrascrivere il medesimo file.

**Azione suggerita:** decidere esplicitamente se mantenere l'artefatto diagnostico, renderlo opzionale o usare un path temporaneo per esecuzione; documentare retention, permessi e concorrenza. Aggiungere il file all'inventario degli effetti collaterali. Nessuna modifica applicativa applicata.


## Riferimenti

- `modules/misc.sh`
- `modules/utils.sh`
- `modules/vm_config.sh`
- `modules/qemu_arguments.sh`
- `modules/graphic.sh`
- `modules/input.sh`
- `launch.sh`
- `docs/audit/inventories/function-declarations-current.csv`
