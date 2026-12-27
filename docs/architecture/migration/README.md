# Piano di migrazione Bash → Python

> Decisione sul linguaggio: ACCEPTED (ADR-002).  
> Strategia di migrazione: PROPOSED (ADR-001).  
> Stato implementazione del motore Python: NOT_IMPLEMENTED.

## Obiettivo

Sostituire progressivamente il motore Bash legacy con un'applicazione Python mantenendo le funzionalità validate e rendendo più affidabile la gestione di VM, processi e servizi. Python è il linguaggio target vincolante per tutto il nuovo codice applicativo.

## Strategia

Migrazione per vertical slice, con il motore Bash ancora disponibile come riferimento fino al raggiungimento dei gate di accettazione. Evitare una riscrittura big-bang e non mantenere due implementazioni permanenti dopo la migrazione.

## Fasi e gate

| Fase | Risultato | Gate per procedere |
|---|---|---|
| 0. Baseline | Inventario e test del comportamento Bash | Ogni funzione ha owner, stato e criterio di verifica |
| 1. Contratti | Modello VM, configurazione, errori, processi | API e schema approvati |
| 2. Core | Lifecycle, cleanup, logging, process manager | Test di lifecycle e fault injection |
| 3. QEMU | Argomenti, processo, QMP | Snapshot e test reali |
| 4. Config | TOML, validatore, importatore legacy | Conversione Windows senza perdita |
| 5. Device | Storage, rete, USB, audio/video/input | Matrice device PASS |
| 6. Servizi/host | TPM, VirtIOFS, HugePages, KVM, VFIO | Test host e cleanup PASS |
| 7. CLI/TUI | Gestione testuale delle VM | Flussi principali end-to-end PASS |
| 8. Dismissione | Rimozione del motore Bash | Nessun elemento obbligatorio aperto; rollback disponibile |

## Documenti operativi

- [Inventario della repository alla baseline](current-inventory.md)
- [Matrice di parità funzionale](functional-parity.md)
- [Decisioni architetturali](decisions.md)
- [Tracciabilità della migrazione](traceability.md)
- [Tracciabilità generale](../traceability.md)

## Regole di avanzamento

- Python è obbligatorio per ogni nuovo componente applicativo; non aggiungere nuove funzionalità al motore Bash.
- Non iniziare una fase se le dipendenze della fase precedente non sono definite.
- Ogni fase produce codice, test, documentazione aggiornata e report.
- I test bloccati per assenza di hardware o privilegi restano BLOCKED, non PASS.
- Le funzionalità non più desiderate vanno marcate DEPRECATED/OUT OF SCOPE con motivazione e approvazione, non eliminate silenziosamente.
- Mantenere un percorso di rollback fino alla validazione su host reale.
- Ogni modifica a requisiti, design, codice o test aggiorna la matrice generale e quella dell'area interessata.

## Stato iniziale

La repository è attualmente prevalentemente Bash e contiene già alcuni script Python ausiliari. La scelta di Python come linguaggio target è approvata; la struttura target resta una proposta e la conversione del motore deve ancora essere implementata. Le righe della matrice che richiedono audit devono essere verificate sul codice e sui comportamenti reali prima di essere dichiarate complete.
