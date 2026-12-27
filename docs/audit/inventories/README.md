# Registri dell'audit

I CSV sono registri distinti per livello di analisi. `function-declarations-current.csv` contiene 173 dichiarazioni statiche con percorso, simbolo e riga iniziale; non contiene ancora il call graph. `globals.csv` contiene 196 righe (132 `DECLARED_ONLY`, 48 `STATIC_WRITE_DETECTED`, 3 `REFERENCED`, 12 `STATIC_DECLARED_AND_REFERENCED`, 1 `STATIC_WRITE_CONTEXT_DEPENDENT`); VM_CONFIG/VM_DEVICES e stato HugePages hanno readers/writers statici mappati; `dependencies.csv` 26 righe (25 staticamente confermate, 1 source disabilitato); `side-effects.csv` 30 effetti con review statica completata; ownership/rollback runtime non verificati; `test-cases.csv` 8 record, tutti NOT_RUN. `functions.csv` contiene 173 record relativi a tutte le dichiarazioni censite, tra cui runtime, configurazione, device, builder QEMU, host e strumenti; il call graph complessivo e i chiamanti non ancora censiti restano incompleti. `configuration.csv` contiene 59 parametri: 16 campi JSON, 33 fallback Bash, 8 campi specifici dei profili VM e 2 array device di profilo. `external-commands.csv` contiene 406 call site statici; le etichette `HOST_MUTATING`, `STANDALONE` e `TEST_HARNESS` descrivono il contesto di provenienza, non l'effetto di ogni singolo comando. Vedi [review comandi esterni](../external-command-review.md). Ogni riga aggiunta deve riferirsi alla baseline Git e contenere riferimenti puntuali al sorgente.

| File | Scopo |
|---|---|
| [function-declarations-current.csv](function-declarations-current.csv) | Dichiarazioni di funzioni Bash rilevate alla baseline corrente; non è un call graph. |
| [functions.csv](functions.csv) | 173 record: tutte le dichiarazioni statiche sono rappresentate; status distribuiti tra 19 STATIC_REVIEWED, 150 STATIC_REVIEWED_CALLERS_PARTIAL, 3 STATIC_DECLARATION_AND_DIRECT_CALLS_PARTIAL, 1 STATIC_DECLARED_NOT_ACTIVE; call graph complessivo non completo |
| [../modules/qemu-support-builders-current.md](../modules/qemu-support-builders-current.md) | Review semantica statica dei builder di supporto; non è un sostituto del catalogo puntuale in `functions.csv` |
| [globals.csv](globals.csv) | Dichiarazioni top-level e scritture implicite rilevate; lettori e lifetime ancora da completare |
| [configuration.csv](configuration.csv) | Parametri, default, tipi e vincoli |
| [external-commands.csv](external-commands.csv) | 406 invocazioni statiche censite su tutti i 49 file Bash/Python tracciati; i record non attestano esecuzione o successo e restano soggetti a review semantica |
| [side-effects.csv](side-effects.csv) | Effetti host e runtime censiti staticamente; ownership e rollback da verificare |
| [dependencies.csv](dependencies.csv) | Dipendenze di caricamento `source` ed esecuzione rilevate staticamente; call graph da completare |
| [test-cases.csv](test-cases.csv) | Casi di test staticamente censiti; stato NOT_RUN finché non eseguiti |

## Regole CSV

- Una riga per elemento logico; usare ID stabili.
- Percorsi relativi alla root repository.
- Numeri di riga riferiti al commit baseline indicato.
- Separare più valori con `;` solo se non è possibile una relazione normalizzata.
- Non inserire password, token o dati sensibili.
- Usare `UNVERIFIED` finché il collegamento non è controllato.
