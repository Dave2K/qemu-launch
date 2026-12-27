# Documentazione qemu-launch

Questa directory raccoglie la documentazione tecnica, architetturale, operativa e di audit del progetto.

La snapshot storica della documentazione precedente è conservata in [`docs.old/`](../docs.old/README.md). La directory `docs/` contiene la documentazione attiva e le guide tecniche ancora in corso di verifica; `docs.old/` conserva la snapshot immutabile dei documenti precedenti.

## Come orientarsi

- **Guide tecniche** raccolgono note QEMU; non tutte le opzioni elencate sono esposte dal launcher né validate su una versione di riferimento.
- **Architettura** descrive la struttura target del motore Python e le decisioni della migrazione.
- **Audit** documenta in modo verificabile il comportamento della repository Bash esistente.
- **Guide operative** descrivono procedure e attività da svolgere sul sistema.
- **Roadmap e tracciamento** raccolgono attività pianificate e lo stato del lavoro.

Le sezioni hanno un proprio indice e definiscono nel rispettivo README l'organizzazione dei documenti di dettaglio. Le convenzioni comuni sono raccolte in [standards.md](standards.md).

## Guide tecniche

Documenti di riferimento su QEMU e sui builder presenti. Il catalogo delle guide è più ampio delle opzioni esposte dal launcher e non è certificato per una release specifica: consultare la [review comparativa](audit/qemu-guides-review.md) prima di riutilizzare gli esempi.

- [Bus e object QEMU](bus_object.md)
- [Comandi vari](comandi_vari.md)
- [Drive QEMU](drive.md)
- [NVMe QEMU](nvme.md)

Le copie originali della snapshot sono disponibili in [`../docs.old/`](../docs.old/README.md).

## Architettura e migrazione Python

La sezione [architecture/](architecture/README.md) descrive l'architettura target, le responsabilità dei componenti, i contratti e il percorso di migrazione dal motore Bash a Python.

Documenti principali:

- [Architettura target](architecture/README.md)
- [Inventario della repository alla baseline](../docs.old/architecture/migration/current-inventory.md)
- [Matrice di parità funzionale](architecture/migration/functional-parity.md)
- [Piano di migrazione](architecture/migration/README.md)
- [Registro delle decisioni](architecture/migration/decisions.md)
- [Tracciabilità generale](architecture/traceability.md)

La documentazione architetturale descrive il target e non costituisce, da sola, prova che i componenti siano già implementati.

## Audit della repository Bash

La sezione [audit/](audit/README.md) raccoglie l'analisi verificabile dell'implementazione Bash esistente, da usare come baseline per progettazione e migrazione.

Documenti principali:

- [Standard, scopo e organizzazione dell'audit](audit/README.md)
- [Registro generale dei lavori](audit/WORKS.md)
- [Tracce delle attività](audit/traces/README.md)
- [Archivio delle tracce concluse o abbandonate](audit/archive/README.md)
- [Piano operativo](audit/plan.md)
- [Mappa dei sorgenti corrente](audit/source-map-current.md)
- [Mappa storica dei sorgenti](../docs.old/audit/source-map.md)
- [Inventari e relativi modelli](audit/inventories/README.md)
- [Schede e modelli di audit](audit/templates/README.md)
- [Lifecycle runtime corrente](audit/entrypoint/runtime-lifecycle-current.md)
- [Scheda storica di launch.sh](../docs.old/audit/entrypoint/launch.sh.md)

Le voci non ancora verificate devono mantenere uno stato esplicito, ad esempio TODO o UNVERIFIED. La presenza di una scheda o di un inventario non equivale al completamento dell'audit.

## Guide operative

- [Note operative correnti](operations.md): profilo Ubuntu, modalità SPICE, logging, servizi ausiliari e validazione CI.
- [Operazioni legacy](../docs.old/operations.md): note storiche da confrontare con il codice.
- [Comportamento operativo documentato](operations.md): profilo Ubuntu, modalità SPICE, logging, servizi ausiliari e validazione CI.
- [Baseline di audit operativo](audit/operations-current.md): fotografia statica riferita al commit indicato nel documento, non automaticamente all'HEAD attuale.
- [Tracciamento autosize SPICE](../AUTOSIZE_TRACKING.md): dettagli diagnostici e storico preesistente del problema; il relativo stato del lavoro è riportato in [TRACE-001](audit/traces/TRACE-001-autosize-spice.md).

## Governance e pubblicazione

- [Stato della repository pubblica e gate di integrazione](repository-publication.md): fotografia verificata di visibilità, branch, CI, licenza e limiti della verifica.

## Convenzioni di organizzazione

- Questo file è l'indice generale: presenta le aree documentali e rimanda ai rispettivi indici.
- I dettagli specifici appartengono alla sezione o al documento di competenza; non duplicare qui le relative specifiche.
- Ogni nuova area documentale deve avere un README che ne spieghi scopo, contenuti e organizzazione.
- Quando un documento viene aggiunto, rinominato, spostato o rimosso, aggiornare i collegamenti di questo indice e quelli degli indici interessati.
- Non dedurre lo stato di implementazione dal solo fatto che esista documentazione: indicare sempre se un contenuto descrive codice esistente, analisi, progetto o attività futura.
- Conservare i documenti storici e le evidenze secondo le regole definite dalla rispettiva area; non eliminare la cronologia per semplificare gli indici.
