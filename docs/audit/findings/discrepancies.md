# Registro delle discrepanze documentali

Questo registro confronta le affermazioni della documentazione precedente con il codice e gli artefatti presenti nel branch dichiarato. Non è un elenco di bug applicativi: registra differenze di provenienza, ambito o accuratezza documentale.

## Baseline di questa ricognizione

- Repository: `Dave2K/qemu-launch`
- Branch: `fix/runtime-lifecycle-safety`
- Commit iniziale: `2eed9966793983613aeb767597947670108cf6cc`
- Metodo: lettura statica dei sorgenti e dei documenti remoti.
- Limite: i test non sono stati eseguiti in questo ambiente; nessun comportamento runtime è certificato da questa ricognizione.

## Stati

- **CONTRADICTED:** il sorgente corrente contraddice l'affermazione documentale.
- **STALE:** l'affermazione descrive una baseline precedente, non il branch corrente.
- **PARTIAL:** l'affermazione è vera solo per una parte dell'ambito.
- **UNVERIFIED:** non ci sono ancora evidenze sufficienti.
- **CONFIRMED:** il confronto con le fonti correnti conferma l'affermazione.

## Registro

| ID | Stato | Affermazione/documento precedente | Evidenza corrente | Valutazione e azione |
|---|---|---|---|---|
| DOC-001 | **CONTRADICTED** | `docs/audit/entrypoint/launch.sh.md` descrive `windows.conf` come configurazione predefinita. | `launch.sh` inizializza `config_file=""` e termina con errore se `-c` non viene fornito. | Correggere la descrizione nella nuova documentazione; non modificare retroattivamente la copia storica. |
| DOC-002 | **STALE** | `docs/audit/README.md`, `source-map.md` e inventari dichiarano la baseline `cbf56b4...`. | La baseline del codice analizzato (`2eed996...`) contiene `modules/process_manager.sh`, assente dalla baseline storica (`cbf56b4...`). I commit successivi sul branch hanno aggiornato la documentazione e non modificato il codice analizzato. | Conservare la provenienza storica e creare una source map separata per il branch corrente. Non mescolare le due baseline. |
| DOC-003 | **STALE** | La source map storica dichiara che nell'albero esaminato non compare una directory root `tests/`. | Il branch corrente contiene `tests/` con una suite Bash e uno script di orchestrazione. | Censire la suite corrente separatamente dalla baseline storica e classificare ogni test per ciò che verifica realmente. |
| DOC-004 | **PARTIAL** | Le specifiche architetturali e la matrice di parità descrivono il target Python. | Nel tree corrente non risultano `src/qemu_launch/` né `pyproject.toml`; è presente `config/load_defaults.py`, usato dal launcher per validare i default JSON ed emettere assegnazioni Bash. | Mantenere le specifiche come blueprint; non descriverle come architettura Python implementata. Il loader esistente non è il motore target. |
| DOC-005 | **UNVERIFIED** | `bus_object.md`, `drive.md`, `nvme.md` e `comandi_vari.md` presentano contenuti tecnici QEMU. | Non è ancora stata identificata una versione QEMU di riferimento né verificata ogni opzione rispetto a quella versione. | Conservare il contenuto storico; verificare ogni affermazione contro la versione dichiarata e aggiornare le guide solo con fonti puntuali. |
| DOC-006 | **CONFIRMED (static)** | La configurazione device supporta in modo generale valori shell quotati e percorsi con spazi. | `vm_config.sh` divide ogni richiesta `VM_DEVICE_REQUESTED` con `IFS=' ' read -ra`; `qemu_arguments.sh` divide `VM_PARAMS_EXTRA` con `read -r -a`. Nessuno dei due parser interpreta quoting shell. | I valori con spazi non sono preservati come un singolo token in questi parser. Documentare la limitazione; non considerarla automaticamente un difetto se i file di configurazione esistenti non la richiedono. |
| DOC-007 | **CONTRADICTED** | La scheda [Builder QEMU di supporto](../modules/qemu-support-builders-current.md) afferma che VirtioFS e TPM vengono avviati prima di `prepare_qemu_arguments()`. | In `launch.sh`, dopo `setup_hugepages`, viene invocato `prepare_qemu_arguments`; solo dopo sono invocati `setup_virtiofsd` e `setup_swtpm`. | Corretto l'ordine nella scheda. Distinguere composizione degli argomenti e avvio dei servizi; nessuna prova dinamica è stata eseguita. |
| DOC-008 | **PARTIAL** | L'inventario configura `config_version` come intero; il loader confronta il valore con 1 ma non verifica il tipo JSON. | `config/load_defaults.py` controlla `data.get("config_version") != 1` senza verificare il tipo; in Python `True == 1`, quindi il JSON booleano `true` supera il confronto. | Specificare il limite nella nuova documentazione e aggiungere un test negativo; nessuna modifica applicativa applicata. |
| DOC-009 | **PARTIAL** | `docs/operations.md` afferma che `LOG_ENABLED=false` disabilita anche la redirezione stdout/stderr di QEMU su file. | Con `QEMU_LOG_ENABLED=false`, `qemu_arguments.sh` omette `-D/-d`, ma `launch.sh` crea comunque un file temporaneo e redirige stdout/stderr per mostrare gli errori; il file viene poi rimosso nei percorsi di successo. | La distinzione è ora esplicitata in `docs/audit/operations-current.md`; conservare `docs/operations.md` come testo storico fino alla migrazione e verificare il collegamento nella nuova struttura. |
| DOC-010 | **PARTIAL** | `docs/nvme.md` usa un controller statico `nvme0` e il bus `nvme0.0` negli esempi, mentre il builder genera ID controller dinamici e passa `bus=$controller_id` al namespace. | `modules/device/nvme.sh:qemu_nvme_attach_device` emette `nvme,id=$controller_id` e `nvme-ns,...,bus=$controller_id`; la compatibilità del bus non è verificata su una versione target. | Allineare gli esempi al builder solo dopo aver verificato la sintassi sulla versione QEMU supportata. |
| DOC-011 | **PARTIAL** | `docs/bus_object.md` presenta `-object driver=qcow2,...` come backend disco. | I builder correnti usano `-drive` per i backend storage; gli `-object` osservati sono `iothread` e oggetti analoghi. L'esempio non è prodotto dal codice e la sua validità QEMU non è verificata. | Correggere la distinzione block backend/QOM object dopo verifica della versione target. |
| DOC-012 | **UNVERIFIED** | `docs/drive.md` presenta un catalogo ampio di opzioni `-drive` e valori/default. | Il builder generico espone solo un sottoinsieme; non esiste una versione QEMU target dichiarata né una matrice di opzioni validate. | Separare opzioni esposte dal launcher da opzioni QEMU generiche e verificare ogni default sulla versione target. |
| DOC-013 | **STALE** | `docs/audit/entrypoint/runtime-lifecycle.md` può essere letto come descrizione del lifecycle corrente. | Il documento è basato sul commit `9d5945a` del branch `docs/python-migration-blueprint`; il branch corrente usa la baseline `2eed996`. Il documento stesso dichiara la distinzione. | Conservarlo come audit storico in `docs.old/`; usare `entrypoint/runtime-lifecycle-current.md` per il branch corrente. |
| DOC-014 | **PARTIAL** | La formulazione storica di `docs/README.md` descriveva le guide come opzioni QEMU «già utilizzate»; la stessa formulazione è conservata nella snapshot `docs.old/README.md`. | L'indice attivo `docs/README.md` è stato riformulato: ora qualifica le guide come note QEMU e rimanda alla review comparativa, chiarendo che non tutte le opzioni sono esposte dal launcher né validate per release. La snapshot conserva il testo precedente; DOC-010–DOC-012 restano aperte per le guide. | Correzione applicata nell'indice attivo. Mantenere la voce PARTIAL finché la ricostruzione delle guide e la verifica su una versione QEMU target non saranno completate.

## Osservazioni confermate da codice, da riportare nella nuova documentazione

- `launch.sh` esegue il loader `config/load_defaults.py`, valuta le assegnazioni prodotte e poi carica il file VM con `source`.
- La configurazione `.conf` è quindi codice Bash eseguibile e deve essere trattata come input fidato.
- Il launcher carica `modules/process_manager.sh` e usa controlli d'identità basati su eseguibile, nome VM e percorso PID file; il solo PID non è considerato sufficiente.
- Il process manager implementa operazioni QMP per `system_powerdown`, `query-status` e `quit`; il flusso di arresto va descritto distinguendo shutdown del guest e terminazione del processo QEMU.
- `tests/test_process_manager.sh` usa mock per verificare identità del processo, PID file, processi zombie e ricerca delle istanze.
- `tests/test_qmp_runtime.sh` usa un server QMP Unix socket finto per verificare handshake e comandi di runtime.
- `tests/run_linux_suite.sh` esegue controlli di sintassi Bash, compilazione Python e test Bash; la sua presenza non dimostra che la suite sia stata eseguita o superata in questa ricognizione.

## Regole di aggiornamento

1. Non cancellare le voci: aggiornare lo stato aggiungendo evidenza e motivazione.
2. Ogni voce deve identificare documento, sorgente e baseline.
3. Distinguere evidenza statica, dinamica e documentale/esterna.
4. Una discrepanza può essere chiusa solo dopo aver aggiornato la nuova documentazione e verificato i riferimenti.
5. Le conclusioni non verificate restano esplicitamente tali.
