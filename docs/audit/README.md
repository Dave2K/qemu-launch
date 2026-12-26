# Audit tecnico della repository Bash

> Stato: avviato. Nessuna conversione Python è inclusa in questa fase.  
> Baseline sorgente: commit `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` sul branch `docs/python-migration-blueprint`.

## Scopo

Questa cartella raccoglie il lavoro necessario per conoscere in modo verificabile l'implementazione Bash esistente prima di progettare e migrare il motore in Python.

L'audit deve rispondere a queste domande:
1. Quali file e componenti compongono il programma?
2. Quali funzioni esistono, chi le richiama e da quali variabili globali dipendono?
3. Quali parametri configurano una VM, con quali default e vincoli?
4. Quali comandi esterni, processi, socket, file e privilegi vengono utilizzati?
5. Quali effetti collaterali avvengono durante avvio, arresto, errore e cleanup?
6. Quali comportamenti devono essere preservati e come li testeremo?
7. Quali script sono parte del prodotto, strumenti di sviluppo, esperimenti o procedure host pericolose?

## Struttura

La struttura segue le categorie effettivamente presenti nella repository, non la futura struttura Python.

| Cartella | Contenuto da auditare |
|---|---|
| [entrypoint/](entrypoint/README.md) | `launch.sh` e sequenza di avvio |
| [modules/](modules/README.md) | Moduli Bash e dipendenze |
| [modules/device/](modules/device/README.md) | Builder dei dispositivi |
| [tools/](tools/README.md) | Menu, monitor e gestione runtime |
| [config/](config/README.md) | `windows.conf`, default e parser |
| [script-test/](script-test/README.md) | Script diagnostici, sperimentali e Python ausiliari |
| [script_passtrough/](script_passtrough/README.md) | Procedure di passthrough e modifiche host |
| [vscode/](vscode/README.md) | Configurazione workspace e automazioni editor |
| [repository/](repository/README.md) | File root, packaging, documentazione e convenzioni |
| [inventories/](inventories/README.md) | Registri strutturati da compilare |
| [templates/](templates/README.md) | Modelli uniformi per le schede di audit |

## Documenti operativi

- [Piano e ordine delle attività](plan.md)
- [Mappa iniziale dei sorgenti](source-map.md)
- [Prima ricognizione delle dichiarazioni di funzione](inventories/function-declarations-initial.md)
- [Scheda iniziale di launch.sh](entrypoint/launch.sh.md)
- [Inventari CSV](inventories/README.md)

## Regole dell'audit

- La baseline è il commit indicato sopra. Se il codice cambia, registrare il nuovo commit e confrontare le differenze.
- I nomi di funzioni, variabili e parametri devono essere copiati dal sorgente effettivo, non dedotti dai nomi dei file.
- Una scansione statica iniziale non è un audit funzionale: occorre seguire chiamate, letture/scritture globali e flussi di errore.
- Distinguere comportamento osservato, ipotesi e decisione futura.
- Non classificare uno script come obsoleto senza comprenderne gli effetti.
- Non eseguire durante l'audit procedure che modificano il sistema host.
- Non convertire file di configurazione Bash eseguendoli come codice durante un import.
- Ogni comportamento rilevante deve ricevere un ID requisito e un criterio di verifica.
- Ogni elemento non verificabile va marcato BLOCKED o UNVERIFIED, mai PASS.

## Stati

`TODO` → `IN_PROGRESS` → `REVIEW` → `DONE`.

Per gli esiti di verifica usare gli stati della [matrice di tracciabilità generale](../architecture/traceability.md).

## Criterio di completamento

L'audit è pronto per la progettazione Python quando:
- tutti i file sorgente sono classificati;
- tutte le funzioni sono inventariate e le chiamate sono mappate;
- le variabili globali hanno lettori, scrittori e proprietari identificati;
- tutte le chiavi di configurazione hanno tipo, default, vincoli e destinazione;
- comandi esterni, privilegi ed effetti collaterali sono documentati;
- la sequenza di lifecycle e i percorsi di cleanup sono rappresentati;
- ogni comportamento obbligatorio ha un requisito e una strategia di test;
- le aree ancora incerte sono esplicitamente elencate.

Il completamento dell'audit non equivale ancora alla parità Python: quest'ultima sarà dimostrata con test durante la migrazione.
