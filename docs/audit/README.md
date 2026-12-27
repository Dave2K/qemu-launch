# Audit tecnico della repository Bash

> **Stato dell'audit:** avviato.  
> **Ambito:** analisi della repository Bash esistente; nessuna conversione Python è inclusa in questa fase.  
> **Baseline storica:** commit `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` sul branch `docs/python-migration-blueprint`.
**Baseline del codice analizzato:** commit `2eed9966793983613aeb767597947670108cf6cc` sul branch `fix/runtime-lifecycle-safety`; i commit successivi hanno aggiornato esclusivamente la documentazione di audit. Vedere [mappa corrente](source-map-current.md).

## 1. Scopo

La snapshot storica è conservata in [`../../docs.old/`](../../docs.old/README.md): 81 file (73 Markdown e 8 CSV), copiati al commit `4d07e5c88fff61282c01327e30e4c7537466892c` e verificati con SHA identici al tree sorgente di quel commit. I file originali restano in `docs/`; la snapshot non è una migrazione completata e va mantenuta immutata.

Questa sezione documenta in modo verificabile l'implementazione Bash esistente, prima della progettazione e della migrazione del motore Python.

L'audit deve chiarire:

1. quali file e componenti compongono il programma;
2. quali funzioni esistono, chi le richiama e da quali variabili dipendono;
3. quali parametri configurano una VM, con default e vincoli;
4. quali comandi esterni, processi, socket, file e privilegi vengono utilizzati;
5. quali effetti collaterali avvengono durante avvio, arresto, errore e cleanup;
6. quali comportamenti devono essere preservati e come verificarli;
7. quali script appartengono al prodotto, agli strumenti di sviluppo, agli esperimenti o a procedure host potenzialmente pericolose.

L'audit descrive il comportamento verificato del codice sorgente. Non deve trasformare ipotesi o intenzioni progettuali in comportamenti dichiarati.

## 2. Organizzazione

La struttura segue le categorie effettivamente presenti nella repository Bash, non la futura struttura Python.

| Area | Contenuto da analizzare | Indice |
|---|---|---|
| Entry point | `launch.sh` e sequenza di avvio | [entrypoint/](entrypoint/README.md) |
| Moduli | Moduli Bash e dipendenze | [modules/](modules/README.md) |
| Dispositivi | Builder dei dispositivi | [modules/device/](modules/device/README.md) |
| Tools | Menu, monitor e gestione runtime | [tools/](tools/README.md) |
| Configurazione | `ubuntu.conf`, `windows.conf`, default e parser | [config/](config/README.md) |
| Script di test | Script diagnostici, sperimentali e Python ausiliari | [script-test/](script-test/README.md) |
| Passthrough | Procedure di passthrough e modifiche host | [script_passtrough/](script_passtrough/README.md) |
| VS Code | Configurazione workspace e automazioni editor | [vscode/](vscode/README.md) |
| Repository | File root, packaging, documentazione e convenzioni | [repository/](repository/README.md) |
| Inventari | Registri strutturati dell'analisi | [inventories/](inventories/README.md) |
| Modelli | Schede uniformi per le evidenze | [templates/](templates/README.md) |

## 3. Gestione delle attività e delle evidenze

L'audit utilizza due livelli distinti:

- **WORKS** registra le attività complessive del progetto: cosa deve essere fatto, in quale stato si trova e qual è il prossimo passo.
- **TRACE** registra la storia di una singola attività: eventi, verifiche, decisioni, impedimenti e risultato.

Documenti di gestione:

- [Registro generale dei lavori](WORKS.md)
- [Tracce delle attività attive](traces/README.md)
- [Archivio delle tracce concluse o abbandonate](archive/README.md)

Ogni attività deve avere un ID TRACE permanente. Il registro deve rimandare alla relativa traccia; la traccia deve riportare lo stesso ID e lo stesso stato del registro.

Le tracce sono append-only: gli eventi già registrati non si riscrivono. Le correzioni si documentano con un nuovo evento che spiega la rettifica. Le attività concluse o abbandonate vengono trasferite in `archive/`, senza cancellarne la storia.

## 4. Documenti operativi dell'audit

- [Piano e ordine delle attività](plan.md)
- [Mappa storica dei sorgenti — baseline cbf56b4](../../docs.old/audit/source-map.md)
- [Mappa dei sorgenti — baseline corrente fix/runtime-lifecycle-safety](source-map-current.md)
- [Mappa dei moduli runtime correnti](modules/runtime-modules-current.md)
- [Modello corrente dei builder QEMU](modules/device-builders-current.md)
- [Review delle guide QEMU legacy](qemu-guides-review.md)
- [Review preliminare della documentazione legacy](findings/legacy-document-review.md)
- [Review preliminare dei comandi esterni](external-command-review.md)
- [Modello di configurazione runtime corrente](config/current-configuration-model.md)
- [Effetti host e rischi operativi correnti](host-effects-current.md)
- [Comportamento operativo corrente](operations-current.md)
- [Osservazioni strutturali sul codice](findings/code-observations.md)
- [Strumenti runtime QEMU correnti](tools/tools-runtime-current.md)
- [Lifecycle runtime corrente](entrypoint/runtime-lifecycle-current.md)
- [Registro delle discrepanze tra documentazione e codice](findings/discrepancies.md)
- [Inventario iniziale delle dichiarazioni di funzione](../../docs.old/audit/inventories/function-declarations-initial.md)
- [Scheda storica di launch.sh](../../docs.old/audit/entrypoint/launch.sh.md)
- [Prima ricostruzione del lifecycle runtime](../../docs.old/audit/entrypoint/runtime-lifecycle.md): baseline specifica distinta da quella generale; riferimento storico non ancora riallineato.
- [Inventari CSV](inventories/README.md)
- [Modelli delle schede](templates/README.md)

## 5. Regole di analisi

- La baseline è il commit indicato all'inizio del documento. Se il codice cambia, registrare il nuovo commit e confrontare le differenze.
- Nomi di funzioni, variabili e parametri devono essere copiati dal sorgente effettivo, non dedotti dai nomi dei file.
- Una scansione statica iniziale non equivale a un audit funzionale: occorre seguire chiamate, letture/scritture globali e flussi di errore.
- Distinguere sempre comportamento osservato, ipotesi, requisito e decisione futura.
- Non classificare uno script come obsoleto senza averne compreso gli effetti.
- Non eseguire procedure che modificano il sistema host durante l'audit.
- Non convertire file di configurazione Bash eseguendoli come codice durante un import.
- Ogni comportamento rilevante deve avere un ID requisito e un criterio di verifica.
- Ogni elemento non verificabile deve restare esplicitamente UNVERIFIED o BLOCKED; non deve essere dichiarato PASS.

## 6. Stati di verifica dell'audit

Gli stati seguenti descrivono l'avanzamento della verifica di un singolo elemento di audit, non lo stato complessivo di un lavoro nel registro WORKS.

`TODO` → `IN_PROGRESS` → `REVIEW` → `DONE`

| Stato | Significato |
|---|---|
| TODO | Elemento individuato, analisi non iniziata |
| IN_PROGRESS | Analisi in corso |
| REVIEW | Analisi completata, in attesa di controllo |
| DONE | Analisi verificata e accettata |

Per gli esiti di verifica e la tracciabilità dei requisiti usare gli stati definiti nella [matrice generale](../architecture/traceability.md). In particolare, `DONE` indica che la scheda di audit è stata completata e revisionata; non significa che la futura implementazione Python sia stata realizzata o verificata.

Gli stati delle attività WORKS/TRACE sono definiti nel [registro generale](WORKS.md) e non devono essere usati al posto degli stati di verifica.

## 7. Criteri di completamento dell'audit

L'audit è pronto per supportare la progettazione Python quando:

- tutti i file sorgente sono classificati;
- tutte le funzioni sono inventariate e le chiamate sono mappate;
- le variabili globali hanno lettori, scrittori e proprietari identificati;
- tutte le chiavi di configurazione hanno tipo, default, vincoli e destinazione;
- comandi esterni, privilegi ed effetti collaterali sono documentati;
- la sequenza di lifecycle e i percorsi di cleanup sono rappresentati;
- ogni comportamento obbligatorio ha un requisito e una strategia di test;
- le aree ancora incerte sono elencate con motivazione e criterio di risoluzione.

Il completamento dell'audit non equivale alla parità Python: quest'ultima dovrà essere dimostrata con test durante la migrazione.

## 8. Manutenzione della documentazione

- Ogni nuova area di audit deve essere aggiunta alla tabella di organizzazione e al relativo indice.
- Ogni nuovo lavoro deve essere registrato in `WORKS.md` e avere una TRACE.
- Ogni cambio di stato deve comparire sia nel registro sia nella cronologia della TRACE.
- Le evidenze devono indicare repository, branch e commit a cui si riferiscono.
- Aggiornare questo README quando cambiano struttura, regole o criteri generali dell'audit.
