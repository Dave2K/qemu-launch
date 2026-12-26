# Registri dell'audit

I CSV sono registri distinti per livello di analisi. `function-declarations-current.csv` contiene 173 dichiarazioni statiche con percorso, simbolo e riga iniziale; non contiene ancora il call graph. `globals.csv`, `dependencies.csv`, `side-effects.csv` e `test-cases.csv` contengono prime estrazioni statiche parziali. `functions.csv` contiene 173 record relativi a tutte le dichiarazioni censite, tra cui runtime, configurazione, device, builder QEMU, host e strumenti; il call graph complessivo e i chiamanti non ancora censiti restano incompleti. `configuration.csv` contiene 57 parametri: 16 campi JSON, 33 fallback Bash e 8 campi specifici dei profili VM; gli override dei valori condivisi e gli elementi device restano documentati nei valori di profilo. `external-commands.csv` contiene 406 call site statici. Ogni riga aggiunta deve riferirsi alla baseline Git e contenere riferimenti puntuali al sorgente.

| File | Scopo |
|---|---|
| [function-declarations-current.csv](function-declarations-current.csv) | Dichiarazioni di funzioni Bash rilevate alla baseline corrente; non è un call graph. |
| [functions.csv](functions.csv) | 173 record: tutte le dichiarazioni statiche sono rappresentate; call graph e semantica restano parziali e alcuni simboli sono inattivi o annidati; il catalogo registra dichiarazioni e chiamate dirette statiche, mentre campi non analizzati restano UNVERIFIED |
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
