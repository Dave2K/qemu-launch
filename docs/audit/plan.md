# Piano operativo dell'audit

## Fase 0 — Congelare la baseline

- [x] Identificare repository e branch di lavoro.
- [x] Registrare il commit sorgente usato come baseline.
- [x] Rilevare l'albero dei file e le categorie principali.
- [ ] Concordare se esistono file locali non versionati da includere nell'audit.
- [ ] Registrare eventuali submodule, release e versioni supportate.

**Output:** baseline riproducibile e source map.

## Fase 1 — Entry point e lifecycle

- [x] Prima lettura di `launch.sh`.
- [x] Rilevare le funzioni dichiarate e i moduli caricati.
- [x] Prima ricostruzione statica del parsing CLI e della risoluzione dei percorsi.
- [ ] Verificare tutti i casi limite e i percorsi relativi.
- [x] Prima ricostruzione statica delle fasi in ordine, con prerequisiti e output.
- [x] Prima ricostruzione statica di segnali, trap, exit code e command substitution.
- [x] Prima ricostruzione statica di avvio foreground/daemon e watcher.
- [x] Prima mappatura statica di PID file, log, socket, file temporanei e cleanup.
- [ ] Definire casi di fault injection per ogni fase.

**Output:** state machine del lifecycle, sequence diagram e test di riferimento.

## Fase 2 — Inventario moduli

- [x] Prima estrazione statica delle dichiarazioni di funzione per file e riga (173 dichiarazioni in `function-declarations-current.csv`).
- [x] Rappresentate in `functions.csv` tutte le 173 dichiarazioni statiche; la completezza degli intervalli e dei chiamanti resta da verificare.
- [x] Trasferire una prima tranche di otto funzioni di `modules/process_manager.sh` in `functions.csv`, con intervalli, tipo, input/output e side effect statici.
- [x] Estendere la review statica a `modules/logging.sh` e `modules/error_handling.sh` (13 funzioni).
- [x] Censire le 20 funzioni dichiarate in `modules/vm_config.sh`, registrando intervalli, riferimenti esterni e chiamate interne staticamente rilevate.
- [x] Prima review semantica delle 20 funzioni `vm_config.sh`; registrati input/output, chiamate note, variabili globali implicite e limiti statici.
- [ ] Verificare con test i casi limite del parser e completare i chiamanti sull'intero repository.
- [x] Censire le 28 funzioni di `modules/vm_device.sh`, le 22 funzioni dei sette builder device e le 3 funzioni di `modules/qemu_arguments.sh`, con intervalli e chiamate dirette rilevate staticamente.
- [x] Prima review semantica delle 28 funzioni `vm_device.sh`; registrati input/output, mutazioni, variabili globali implicite e chiamanti noti.
- [x] Prima review semantica delle 22 funzioni nei sette builder device; registrati contratti statici, variabili globali, stato condiviso e call site noti.
- [ ] Verificare con fixture le combinazioni controller/IOThread, l'ordine degli argomenti e i token QEMU generati.
- [x] Registrate le incoerenze statiche dei builder e del parser device (OBS-013, OBS-030, OBS-033); le correzioni applicative restano da testare.
- [x] Prima review semantica statica di `modules/host_info.sh` (11 funzioni) e `modules/sw_support.sh` (7 funzioni); registrati contratti, dipendenze, effetti host e variabili implicite.
- [x] Prima review semantica statica di `modules/misc.sh` e `modules/utils.sh`; registrati cleanup, riparazioni host, duplicazioni e scope implicito.
- [x] Prima review semantica statica di `tools.sh` e `tools_utils.sh`; catalogati menu, hotplug USB, shutdown, terminazione e diagnostica.
- [x] Rappresentare in `functions.csv` tutte le 173 dichiarazioni statiche; mantenere espliciti i limiti del call graph e le funzioni inattive/annidate.
- [ ] Completare il call graph repository-wide e verificare i chiamanti residui.
- [x] Cercati i caller delle 12 funzioni prima marcate UNVERIFIED in tutti i 49 file `.sh`/`.py`; 6 call map dirette e 6 predicate senza caller diretto trovato.
- [ ] Completare chiamanti e chiamate effettuate per le 150 funzioni ancora `CALLERS_PARTIAL`; mantenere i 6 predicate host_info come parziali senza caller diretto.
- [x] Inventariate 196 righe globals: 132 `DECLARED_ONLY`, 48 `STATIC_WRITE_DETECTED`, 3 `REFERENCED`, 12 `STATIC_DECLARED_AND_REFERENCED` e 1 `STATIC_WRITE_CONTEXT_DEPENDENT`; lettori/lifetime non completi.
- [x] Mappati readers/writers di `VM_CONFIG`, `VM_DEVICES` e sette globali HugePages (OBS-028).
- [ ] Completare lettori/scrittori per le restanti 187 voci e verificare scope/lifetime.
- [x] Prima classificazione di sei predicate `host_info` senza caller diretto rilevato (OBS-027); non equivalgono a codice certamente morto.
- [ ] Identificare funzioni duplicate o sovrapposte.
- [ ] Separare funzioni pure da funzioni con side effect.
- [x] Prima mappa delle dipendenze esplicite di caricamento `source`/esecuzione da `launch.sh` e `tools.sh`.
- [ ] Rilevare dipendenze implicite dall'ordine di `source` e chiamate tra funzioni.

**Output:** inventario funzioni, grafo chiamate e grafo dipendenze.

## Fase 3 — Configurazione

- [x] Prima ricognizione statica di `ubuntu.conf`, `windows.conf`, `defaults.json` e loader Python.
- [x] Prima tranche di 59 parametri: 16 campi JSON, 33 fallback Bash, 8 campi specifici dei profili e 2 array `VM_DEVICE_REQUESTED`.
- [x] Confrontati i principali override Ubuntu/Windows e ricostruita la pipeline di parsing/dispatch dei device.
- [ ] Completare la copertura di ogni parametro, override, path derivato e consumer; 59 righe non equivalgono ancora a un catalogo completo.
- [ ] Estrarre ogni parametro e il suo consumer da entrambe le configurazioni.
- [ ] Individuare default e fallback applicati dai moduli.
- [ ] Registrare tipo, unità, valori ammessi e validazioni.
- [ ] Individuare espansioni shell, path relativi e valori derivati.
- [ ] Tracciare ogni parametro fino agli argomenti QEMU o agli effetti host.
- [ ] Definire il comportamento di import legacy senza eseguire codice Bash.

**Output:** catalogo parametri e schema dichiarativo proposto.

## Fase 4 — QEMU e dispositivi

- [x] Prima ricostruzione statica dei builder globali e dei builder per device.
- [x] Prima review semantica dei builder di supporto (grafica, audio, HugePages, CPU pinning, VirtioFS e TPM), con effetti host e questioni aperte documentati.
- [x] Verificare l'ordine statico tra setup HugePages, composizione degli argomenti QEMU e avvio di VirtioFS/TPM; correggere la scheda in caso di divergenza.
- [ ] Verificare gli argomenti prodotti con fixture e QEMU della versione di riferimento.
- [ ] Registrare ordine e ripetizione degli argomenti.
- [ ] Tracciare controller, bus, device, ID e dipendenze.
- [ ] Rilevare differenze tra profili e sistemi guest.
- [ ] Documentare compatibilità e versioni QEMU richieste.
- [ ] Preparare fixture/snapshot degli argomenti attuali.

**Output:** catalogo device e baseline command line.

## Fase 5 — Servizi e host

- [x] Prima ricognizione statica di swtpm, virtiofsd e HugePages.
- [x] Prime tranche incrementali dell'inventario comandi esterni; consolidate in 406 call site statici su tutti i 49 file `.sh`/`.py` tracciati.
- [x] Estendere l'inventario comandi esterni a `misc.sh` e `utils.sh`, distinguendo le invocazioni attive dall'helper host non chiamato.
- [x] Prima tranche comandi esterni degli strumenti interattivi (`tools.sh`, `tools_utils.sh`), incluse operazioni HMP/USB e diagnostica.
- [x] Prima tranche comandi esterni del launcher (`launch.sh`), inclusi startup QEMU, PID file, watcher e SPICE.
- [x] Prima tranche comandi esterni dei servizi HugePages, VirtioFS, swtpm, CPU pinning e caricamento moduli device.
- [x] Censire gli script host-mutating autonomi di passthrough/GPU senza eseguirli; evidenziati gli effetti su GRUB, modprobe, modules-load e initramfs.
- [x] Censire utility standalone di diagnostica e prototipi VirtioFS; identificati effetti di permessi estesi su firmware, workspace, socket e disco VM.
- [x] Censiti 8 record test: runner Linux + 7 test Bash; separati mock, fixture temporanee e server QMP fittizio. Tutti `NOT_RUN`.
- [x] Completata la prima scansione statica dei moduli logging/error handling e degli script Python di supporto; aggiunti i soli comandi esterni effettivi individuati in `logging.sh`.
- [x] Scansione statica di tutti i 49 file `.sh`/`.py` tracciati; 406 call site in `external-commands.csv` (copertura nominale, non verifica dinamica).
- [x] Prima classificazione per contesto e frequenza in `external-command-review.md`.
- [ ] Verificare exit status, timeout, fallback e requisiti di pacchetto per i comandi runtime.
- [x] Confrontata la sezione logging operativo con il codice; registrata la differenza tra log persistente e cattura temporanea (DOC-009/OBS-026).
- [x] Aggiornate le schede host/lifecycle con la copertura 406 call site e la cattura temporanea stdout/stderr.
- [x] Confronto statico delle quattro guide QEMU legacy con i builder; registrate differenze e limite di versione (DOC-010–DOC-012).
- [x] Prima classificazione dei documenti legacy e definizione dei gate per la migrazione `docs/` → `docs.old/`.
- [x] Prima verifica dei link Markdown: 71 file controllati, nessun target relativo mancante; anchor e link HTML restano da verificare.
- [x] Creato snapshot `docs.old/` con tutti gli 81 file legacy (73 Markdown, 8 CSV); verificati 81/81 blob SHA identici.
- [ ] Definire la nuova struttura `docs/`, mappare i documenti correnti e verificare link/anchor.
- [ ] Rimuovere i vecchi contenuti da `docs/` solo dopo la ricostruzione e la verifica completa.
- [x] Registrata la classificazione imprecisa delle guide QEMU nell'indice generale (DOC-014).
- [ ] Inventariare binari, pacchetti, moduli kernel e gruppi richiesti.
- [x] Prima identificazione delle operazioni privilegiate e dei principali comandi sudo.
- [x] Prima matrice dei principali side effect su processi, file, socket, permessi, kernel e configurazione boot.
- [x] Review statica di tutti i 30 side effect registrati; classificati privilegi, condizioni, cleanup e rischi noti.
- [x] Aggiunto l'artefatto persistente `qemu_args.txt` all'inventario effetti (EFF-030); identificato il path VirtIOFS non collegato al daemon (OBS-034).
- [ ] Verificare dinamicamente ownership/rollback in ambiente isolato e controllato.
- [ ] Documentare cleanup normale, errore parziale e crash.
- [ ] Analizzare VFIO/IOMMU solo in modalità read-only.

**Output:** schede servizio, matrice privilegi e registro side effect.

## Fase 6 — Interfacce e strumenti

- [ ] Separare menu, logica di dominio e comandi monitor.
- [x] Prima ricostruzione statica dei flussi USB, shutdown, terminate e informazioni VM.
- [x] Prima classificazione degli script di `script-test/` (runner, test, diagnostica e prototipi).
- [x] Prima classificazione delle procedure di `script_passtrough/`; nessuno script host-mutating eseguito.
- [ ] Analizzare workspace e task editor presenti.
- [ ] Definire contratti CLI non interattivi e messaggistica.

**Output:** casi d'uso e classificazione degli strumenti.

## Fase 7 — Baseline dei test

- [x] Individuare la suite automatizzata `tests/` e gli script diagnostici/prototipi.
- [x] Prima classificazione statica dei sette test Bash e del runner Linux; inventario 8 record complessivi.
- [ ] Eseguire la suite in ambiente Linux controllato e registrare output/ambiente.
- [ ] Associare ogni test ai requisiti verificati e completare le lacune dell'inventario.
- [ ] Registrare prerequisiti, privilegi, hardware e side effect.
- [ ] Definire test unitari senza QEMU reale.
- [ ] Definire test d'integrazione con processi fake.
- [ ] Definire test di sistema su host Linux controllato.
- [ ] Separare PASS, FAIL, BLOCKED e NOT TESTED.

**Output:** piano di test di parità e report baseline.

## Fase 8 — Review e autorizzazione alla progettazione

- [ ] Riesaminare tutte le matrici per tracce mancanti.
- [ ] Risolvere funzioni, moduli e test orfani.
- [ ] Approvare le decisioni architetturali aperte.
- [ ] Definire priorità e vertical slice della nuova documentazione; lo snapshot legacy è già preservato in `docs.old/`.
- [ ] Autorizzare la prima implementazione Python.

**Gate:** nessuna funzionalità essenziale sconosciuta o senza criterio di verifica.
