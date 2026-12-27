# Registro generale dei lavori — qemu-launch

Questo documento è il registro ufficiale delle attività di analisi, manutenzione, sviluppo e miglioramento del progetto. Ogni attività ha un ID TRACE permanente e una cronologia dedicata.

## 1. Come leggere il registro

Ogni riga rappresenta un lavoro, non un singolo evento. Il registro fornisce una vista sintetica; la TRACE collegata conserva la storia completa.

- **Stato** indica la condizione operativa corrente del lavoro.
- **Orizzonte** indica quando è previsto affrontarlo.
- **Prossimo passo** identifica l'azione concreta necessaria per avanzare.

Il registro e la TRACE devono essere coerenti. Ogni cambio di stato va riportato in entrambi.

## 2. Registro

| ID | Lavoro | Stato | Orizzonte | Priorità | Prossimo passo | TRACE |
|---|---|---|---|---|---|---|
| TRACE-001 | Risolvere autosize SPICE / Remote Viewer per Ubuntu 26.04 Desktop | **Bloccato** | Immediato | Alta | Ricevere la diagnostica guest richiesta e confrontarla con la command line QEMU effettiva | [TRACE-001](traces/TRACE-001-autosize-spice.md) |
| TRACE-002 | Completare l'audit tecnico della repository Bash | **In corso** | Attivo | Alta | Proseguire con inventario puntuale di funzioni, variabili globali, configurazione e side effect | [TRACE-002](traces/TRACE-002-audit-bash.md) |
| TRACE-004 | Definire e applicare gli standard documentali | **In corso** | Attivo | Alta | Concordare il trattamento delle guide tecniche QEMU non ancora verificate | [TRACE-004](traces/TRACE-004-documentation-standards.md) |
| TRACE-005 | Ricostruire il comportamento del codice e migrare la documentazione verificata | **In lavorazione** | Attivo | Alta | Risolvere con fixture i rilievi OBS-030–OBS-035; completare il call graph delle 150 funzioni con caller parziale, readers/writers delle 187 globals residue e la review semantica dei 406 comandi; verificare anchor/link HTML e ricostruire `docs/` usando `docs.old/` come snapshot immutabile | [TRACE-005](traces/TRACE-005-documentation-reconstruction.md) |
| TRACE-003 | Progettare e realizzare il gestore multi-VM testuale | **Da iniziare** | Futuro, subordinato a TRACE-001 | Media | Avviare la progettazione solo dopo la conclusione del lavoro autosize | [TRACE-003](traces/TRACE-003-vm-manager.md) |
| TRACE-006 | Preparare la repository pubblica e integrare il branch di lavoro in main | **Concluso** | Immediato | Alta | Nessuno; PR #1 chiusa come superata senza merge, workflow CI mantenuto su main | [TRACE-006](traces/TRACE-006-publication-and-main-integration.md) |

## 3. Stati dei lavori

Gli stati descrivono il ciclo di vita dell'attività, non il grado di verifica di una singola evidenza tecnica.

| Stato | Definizione |
|---|---|
| Da iniziare | Lavoro registrato, mai avviato |
| In corso | Lavoro avviato, ma non attualmente in esecuzione |
| In lavorazione | Lavoro sul quale si sta operando attivamente |
| Sospeso | Lavoro interrotto volontariamente, con possibilità di ripresa |
| Bloccato | Lavoro impossibilitato a proseguire per una dipendenza o un impedimento identificato |
| Abbandonato | Lavoro interrotto definitivamente senza completamento |
| Concluso | Lavoro completato secondo il proprio obiettivo e i criteri di accettazione |

Un lavoro non diventa `Concluso` solo perché il codice è stato modificato: devono essere documentati risultato e verifiche. Un lavoro `Bloccato` deve indicare l'impedimento e il passo necessario per rimuoverlo.

## 4. Orizzonte e tipologia

L'orizzonte è indipendente dallo stato.

| Orizzonte | Significato |
|---|---|
| Immediato | Attività prioritaria da affrontare appena possibile |
| Attivo | Attività attualmente nel ciclo di lavoro |
| Backlog | Attività individuata e sufficientemente definita, ma non ancora pianificata per l'avvio |
| Pianificato | Attività prevista in una sequenza o fase successiva |
| Futuro | Idea o miglioramento previsto più avanti, anche se non ancora dettagliato |

Indicazioni:

- **Da implementare**: lavoro definito e registrato, normalmente `Da iniziare` con orizzonte `Backlog` o `Pianificato`.
- **Lavori futuri**: attività o miglioramenti collocati nell'orizzonte `Futuro`; possono avere dettagli ancora da definire.
- Non creare registri separati per backlog, implementazioni e lavori futuri: questo file resta l'unica vista ufficiale.

## 5. Regole di gestione

1. Assegnare a ogni nuovo lavoro il successivo ID TRACE disponibile. Gli ID non si riutilizzano.
2. Creare una TRACE individuale nella directory `traces/` quando il lavoro viene registrato.
3. Registrare nel lavoro obiettivo, ambito, priorità, dipendenze, criteri di completamento e prossimo passo.
4. Ogni cambio di stato deve riportare stato precedente, nuovo stato e motivo nella cronologia TRACE; aggiornare contestualmente questa tabella.
5. Aggiornare `Ultimo aggiornamento` nella TRACE a ogni evento significativo.
6. Non riscrivere gli eventi precedenti: la cronologia è append-only. Le correzioni sono nuovi eventi esplicativi.
7. I lavori conclusi o abbandonati vengono trasferiti in `archive/`; il loro ID e la loro storia restano permanenti. Il registro mantiene il riferimento all'archivio.
8. I lavori sospesi o bloccati restano tra le tracce attive finché non vengono conclusi o abbandonati.
9. Non registrare come fatto un risultato non verificato. Distinguere sempre osservazioni, ipotesi, decisioni e verifiche.
10. Usare date e orari nel formato `YYYY-MM-DD HH:MM`, in UTC. Se una data storica o un orario non è disponibile, dichiararlo: non ricostruirlo per supposizione.

## 6. Formato e aggiornamento della TRACE

Ogni TRACE deve contenere almeno:

- ID permanente, titolo e descrizione;
- data di apertura/registrazione;
- data di inizio effettivo;
- data di conclusione oppure `Non concluso`;
- stato corrente e motivo;
- ultimo aggiornamento;
- obiettivo e criteri di completamento;
- ambito e attività escluse;
- dipendenze e impedimenti;
- cronologia con data/ora UTC;
- risultato finale, quando concluso;
- riferimenti a documenti, file, commit, test ed evidenze.

Per il modello operativo e le regole di archiviazione vedere [README delle tracce](traces/README.md) e [README dell'archivio](archive/README.md).

## 7. Provenienza delle attività iniziali

- TRACE-001 deriva dal tracciamento esistente [AUTOSIZE_TRACKING.md](../../AUTOSIZE_TRACKING.md). Il documento originale viene mantenuto come riferimento fino a una migrazione esplicita e verificata dei suoi contenuti.
- TRACE-002 rappresenta il lavoro di audit già avviato e documentato in questa directory.
- TRACE-003 raccoglie la roadmap del precedente documento Implementazioni future. Dopo il trasferimento dei contenuti nella TRACE e in questo registro, il documento separato è stato rimosso per mantenere una sola fonte ufficiale.
- TRACE-004 registra il lavoro di standardizzazione della documentazione.
- TRACE-005 registra la ricostruzione verificata del comportamento e la migrazione della documentazione.
- TRACE-006 registra i controlli di pubblicazione, l'aggiunta della CI, l'integrazione controllata in `main` e la successiva chiusura della PR #1 superata.
