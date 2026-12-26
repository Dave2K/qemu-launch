# Tracciabilità generale — qemu-launch Python migration

> Stato: baseline iniziale, incompleta.  
> Baseline sorgente: commit `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`, originariamente sul branch `docs/python-migration-blueprint`.  
> Branch di manutenzione documentale: `fix/runtime-lifecycle-safety`.  
> Scopo: mantenere una catena bidirezionale tra repository Bash, requisiti, architettura Python, implementazione e test.

## 1. Scopo e regole

Questo documento è l'indice generale della tracciabilità. Ogni area mantiene inoltre il proprio documento `traceability.md` con i riferimenti puntuali.

La tracciabilità è bidirezionale:
- **Forward:** comportamento sorgente → requisito → area/modulo target → test → evidenza.
- **Backward:** test o modulo → requisito coperto → comportamento sorgente o decisione approvata.

Una relazione può essere molti-a-molti. Non assumere corrispondenze uno-a-uno tra file Bash e moduli Python.

Riferimento metodologico: NASA Software Engineering Handbook, SWE-059, SWE-064 e SWE-072. Le matrici aiutano a individuare requisiti senza implementazione/test e codice o test senza requisito associato. Vedi [SWE-059](https://swehb.nasa.gov/spaces/SWEHBVB/pages/32604521/SWE-059%2B-%2BBidirectional%2BTraceability%2BBetween%2BSoftware%2BRequirements%2Band%2BSoftware%2BDesign), [SWE-064](https://swehb.nasa.gov/spaces/SWEHBVB/pages/32604529/SWE-064%2B-%2BBidirectional%2BTraceability%2BBetween%2BSoftware%2BDesign%2Band%2BSoftware%2BCode) e [SWE-072](https://swehb.nasa.gov/spaces/SWEHBVB/pages/32604549/SWE-072%2B-%2BBidirectional%2BTraceability%2BBetween%2BSoftware%2BTest%2BProcedures%2Band%2BSoftware%2BRequirements).

## 2. Identificatori

Gli ID sono stabili, non devono essere riutilizzati e seguono il formato `PREFIX-NNN` (tre cifre). Lo stesso ID deve identificare lo stesso requisito nella matrice generale, nella matrice locale e nella matrice di parità:
- `CORE-xxx`: lifecycle, stato, processi, logging ed errori.
- `CFG-xxx`: configurazione e import legacy.
- `DEV-xxx`: dispositivi virtuali.
- `SVC-xxx`: servizi ausiliari.
- `HOST-xxx`: sistema host, privilegi e passthrough.
- `QEMU-xxx`: argomenti, processo, QMP/HMP e monitoraggio.
- `IF-xxx`: CLI, TUI e futura GUI.
- `TEST-xxx`: requisiti trasversali di test e qualità.
- `MIG-xxx`: regole e gate di migrazione.

Gli ID della [matrice di parità](migration/functional-parity.md) sono il riferimento comune. Ogni requisito deve avere lo stesso ID in tutte le matrici che lo riportano. Se un requisito viene diviso o accorpato, aggiornare contestualmente tutti i riferimenti e non riutilizzare gli ID ritirati.

## 3. Stati di tracciabilità

| Stato | Significato |
|---|---|
| UNVERIFIED | Collegamento ipotizzato, da verificare sul codice |
| TRACED | Origine e destinazione identificate |
| SPECIFIED | Comportamento e criterio di verifica definiti |
| IMPLEMENTED | Codice target presente |
| VERIFIED | Test superato con evidenza registrata |
| BLOCKED | Verifica impedita da ambiente, privilegi o hardware |
| DEPRECATED | Esclusione approvata, motivata e tracciata |

**UNVERIFIED non equivale a TRACED; IMPLEMENTED non equivale a VERIFIED.** La documentazione iniziale non certifica la copertura del codice.

## 4. Matrice generale per area

| Area | Origine principale da verificare | Requisiti | Documento di area | Target Python | Test/evidenza | Stato |
|---|---|---|---|---|---|---|
| Core | `launch.sh`, `modules/logging.sh`, `modules/error_handling.sh`, `modules/utils.sh` | CORE-* | [core/traceability.md](core/traceability.md) | `core/` | Lifecycle, fault injection, processi | UNVERIFIED |
| Config | `windows.conf`, `modules/fallback_config.sh`, `modules/vm_config.sh` | CFG-* | [config/traceability.md](config/traceability.md) | `config/` | Fixture e conversione legacy | UNVERIFIED |
| Devices | `modules/vm_device.sh`, `modules/device/*.sh`, `modules/audio.sh`, `graphic.sh`, `input.sh` | DEV-* | [devices/traceability.md](devices/traceability.md) | `devices/` | Snapshot e test QEMU | UNVERIFIED |
| Services | `modules/swtpm.sh`, `modules/virtiofs.sh`, `modules/hugepages.sh` | SVC-* | [services/traceability.md](services/traceability.md) | `services/` | Processi fake e host reale | UNVERIFIED |
| Host | `modules/host_info.sh`, `sw_support.sh`, `misc.sh`, `script_passtrough/` | HOST-* | [host/traceability.md](host/traceability.md) | `host/` | Test read-only e host dedicato | UNVERIFIED |
| QEMU | `modules/qemu_arguments.sh`, `tools_utils.sh` | QEMU-* | [qemu/traceability.md](qemu/traceability.md) | `qemu/` | Argomenti, QMP, processo | UNVERIFIED |
| Interfaces | `tools.sh`, `tools_utils.sh` | IF-* | [interfaces/traceability.md](interfaces/traceability.md) | `interfaces/` | CLI/TUI e test non interattivi | UNVERIFIED |
| Testing | suite e script in `tests/`, `script-test/` | TEST-* | [testing/traceability.md](testing/traceability.md) | `tests/` | Report riproducibili | UNVERIFIED |
| Migration | intera repository e decisioni di progetto | MIG-* | [migration/traceability.md](migration/traceability.md) | trasversale | Gate di fase e review | UNVERIFIED |

I percorsi sono punti di partenza ricavati dall'albero repository; non costituiscono ancora un inventario completo di funzioni, variabili o dipendenze.

## 5. Requisiti trasversali

| ID | Requisito | Verifica |
|---|---|---|
| TEST-001 | Ogni requisito obbligatorio ha almeno un test o una verifica manuale motivata | Query matrice requisiti senza test |
| TEST-002 | Ogni test verifica uno o più requisiti identificati | Query test orfani |
| TEST-003 | Ogni modulo target ha requisito, decisione o motivazione tecnica | Review moduli orfani |
| TEST-004 | Test e report identificano commit, ambiente e versione QEMU | Metadati report |
| TEST-005 | I test BLOCKED non vengono conteggiati come PASS | Controllo report |
| TEST-006 | Test privilegiati non modificano host condivisi/CI | Review sicurezza |
| MIG-001 | Nessuna funzionalità Bash obbligatoria viene rimossa senza decisione approvata | Gate dismissione |
| MIG-002 | Ogni area ha matrice locale aggiornata | Review PR |
| MIG-003 | Le modifiche ai requisiti aggiornano impatti, codice e test collegati | Review bidirezionale |

## 6. Regole per i riferimenti sorgente

Ogni riga locale deve indicare:
1. percorso relativo al repository;
2. funzione, variabile, chiave di configurazione o sezione precisa;
3. comportamento osservabile, inclusi default ed errori;
4. requisito ID;
5. documento/decisione target;
6. modulo Python previsto (o motivazione se non applicabile);
7. test ID e fixture, quando assegnati; se il test non è ancora definito, indicare la strategia di verifica prevista e mantenere lo stato UNVERIFIED;
8. stato e riferimento all'evidenza.

Quando possibile, usare link GitHub con linee o anchor a commit specifico. Durante l'audit iniziale, i nomi di funzioni e variabili devono essere copiati dal sorgente verificato, mai dedotti dal nome del file.

## 7. Regole per chiudere una traccia

Una traccia è VERIFIED solo se:
- l'origine è stata verificata sul branch/commit dichiarato;
- il requisito è formulato in modo osservabile e non ambiguo;
- il design target è identificato;
- il codice Python è collegato a quel requisito;
- il test è riproducibile e il report è archiviato;
- gli effetti collaterali e il cleanup sono verificati.

Per funzionalità hardware dipendenti dall'host, registrare modello/configurazione, kernel, QEMU, privilegi e risultato. Se non eseguibile, mantenere BLOCKED con motivazione e procedura manuale.

## 8. Manutenzione

Aggiornare le tracce nella stessa PR che modifica requisito, design, codice o test. Ogni review di fase deve controllare:
- requisiti senza design;
- design senza requisito;
- codice senza requisito;
- requisiti senza test;
- test senza requisito;
- tracce obsolete verso file o funzioni rinominate.

## 9. Stato iniziale e prossima attività

La matrice è uno scheletro di governance: non dichiara completato l'audit della repository. Il prossimo lavoro è l'estrazione puntuale di funzioni, variabili globali, chiavi di configurazione, comandi esterni, privilegi ed effetti collaterali, quindi il popolamento delle matrici locali. La conversione Python resta subordinata a questo audit.
