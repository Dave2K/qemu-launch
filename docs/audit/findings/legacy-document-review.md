# Review preliminare della documentazione legacy

## Scopo e provenienza

Questa review classifica i documenti presenti in `docs/` prima della migrazione in `docs.old/`. La classificazione è basata sulla lettura dei file e sul confronto statico con il codice del branch `fix/runtime-lifecycle-safety`, baseline sorgente `2eed9966793983613aeb767597947670108cf6cc`.

**Stato:** prima passata completata; la migrazione non è ancora stata eseguita. I target dei link Markdown relativi a file sono stati controllati (zero destinazioni mancanti); anchor, link HTML, riferimenti definiti separatamente e verifica post-migrazione restano aperti.

## Classificazione

| Documento/area | Categoria | Esito del confronto | Destinazione prevista |
|---|---|---|---|
| `docs/README.md` | Indice generale legacy | Orienta tra guide, architettura, audit e operazioni; non è fonte di comportamento. La descrizione delle guide QEMU come opzioni già usate è troppo ampia. | Conservare in `docs.old/`; creare un nuovo indice basato sui documenti verificati. |
| `docs/operations.md` | Guida operativa | Parti su PID identity, cleanup, HugePages, VirtIOFS e permessi sono coerenti con il codice. La nota su logging QEMU non distingue la cattura temporanea (DOC-009); il comportamento corretto è riportato in `docs/audit/operations-current.md`. Il profilo Kubuntu citato non è presente come file nel branch. | Conservare il testo come storico; usare la scheda corrente per il comportamento effettivo. |
| `docs/bus_object.md` | Guida tecnica QEMU | L'esempio `-object driver=qcow2` non corrisponde al builder corrente, che usa `-drive`; validità/versione non verificata (DOC-011). | Conservare; non certificare senza versione QEMU target. |
| `docs/drive.md` | Catalogo opzioni QEMU | Catalogo più ampio dei parametri esposti dal builder; default e disponibilità non legati a una versione target (DOC-012). | Conservare; separare opzioni QEMU generiche da quelle esposte dal launcher. |
| `docs/nvme.md` | Guida tecnica QEMU | Struttura controller/drive/namespace compatibile a livello generale; ID e notazione bus degli esempi non coincidono con l'output del builder (DOC-010). | Conservare; verificare la sintassi sulla versione target. |
| `docs/comandi_vari.md` | Appunti host | Comandi manuali diagnostici e installazione pacchetti; non sono invocati dal launcher. Alcuni modificano l'host. | Conservare come appunti legacy; non promuovere a runbook senza review. |
| `docs/audit/entrypoint/launch.sh.md` | Audit storico | Baseline `cbf56b4`; dimensione e default descritti non rappresentano il branch corrente. Il default `windows.conf` è contraddetto dal launcher (DOC-001/002). | Conservare in `docs.old/`; usare la scheda lifecycle corrente. |
| `docs/audit/source-map.md` | Mappa storica | Baseline `cbf56b4`; non include la struttura corrente completa e dichiara assente la directory test (DOC-002/003). | Conservare in `docs.old/`; usare `source-map-current.md`. |
| `docs/audit/entrypoint/runtime-lifecycle.md` | Audit storico | Baseline `9d5945a` su `docs/python-migration-blueprint`; il file dichiara già che non è evidenza della baseline generale. | Conservare in `docs.old/`; usare `entrypoint/runtime-lifecycle-current.md`. |
| `docs/architecture/migration/current-inventory.md` | Inventario storico/target | Fotografia della baseline `cbf56b4`; utile come storia della migrazione, non come inventario corrente. | Conservare in `docs.old/`; mantenere i blueprint con stato esplicito. |
| `docs/architecture/**` | Blueprint architetturale | Python è decisione approvata; specifiche TOML e altre aree restano proposte. Non descrive l'implementazione Bash corrente. | Conservare; trasferire nella nuova documentazione come area target separata. |
| `docs/audit/*-current.md`, `config/current-configuration-model.md` | Audit corrente | Baseline statica `2eed996`; documentano codice, inventari e limiti. I test runtime non sono stati eseguiti. | Migrare nella nuova `docs/audit/` preservando contenuti e provenienza. |
| `docs/audit/inventories/**` | Inventari strutturati | 173 funzioni, 196 righe globals, 26 dipendenze, 30 side effects, 8 test case, 59 parametri config e 406 call site esterni. Copertura/semantica non uniforme; vedi README inventari. | Migrare nella nuova `docs/audit/inventories/`. |
| `docs/audit/findings/**`, `traces/**`, `WORKS.md`, `plan.md` | Registro audit | Contengono osservazioni, discrepanze e storia delle attività; non sono specifiche applicative. | Migrare integralmente nella nuova `docs/audit/`. |

## Gate prima della migrazione

1. Completare il confronto delle affermazioni operative con i sorgenti e associare ogni conferma/discrepanza a un riferimento.
2. Verificare tutti i link Markdown relativi, inclusi link tra documenti che cambieranno percorso.
3. Definire l'albero della nuova `docs/` e la mappa esplicita old path → new path.
4. Mantenere immutata la snapshot `docs.old/` già creata e verificata; non sovrascriverla con la nuova documentazione.
5. Ricostruire `docs/` copiando/migrando soltanto i documenti audit correnti e i contenuti verificati; mantenere architettura target separata dall'implementazione.
6. Verificare che ogni file originale sia presente in `docs.old/`, che nessun file sia stato perso e che tutti i link della nuova documentazione siano validi.

## Snapshot legacy preservato

Al commit `4d07e5c88fff61282c01327e30e4c7537466892c` sono stati copiati tutti gli 81 file da `docs/` a `docs.old/` mantenendo gli stessi blob Git: 73 Markdown e 8 CSV, 81/81 SHA identici. La directory originale `docs/` è rimasta intatta; nessun file è stato eliminato o spostato fuori dalla root. Questo snapshot è il riferimento immutabile per il confronto durante la ricostruzione. La successiva rimozione dei vecchi contenuti da `docs/` avverrà solo dopo la creazione e verifica della nuova documentazione.


## Verifica dei collegamenti Markdown

Prima passata eseguita sui 71 file Markdown tracciati in `docs/`: **nessun target relativo a file mancante**. Il controllo escludeva blocchi di codice e URL esterni e verificava l'esistenza del file target o del README della directory. Gli anchor `#heading`, i link HTML e i riferimenti Markdown definiti separatamente non sono ancora stati verificati. La verifica dovrà essere ripetuta dopo la migrazione perché i percorsi relativi cambieranno.
