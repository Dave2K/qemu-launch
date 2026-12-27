# Tracciabilità — Processo di migrazione

> Stato: regole di processo proposte.

| Requisito | Origine | Artefatto | Gate | Stato |
|---|---|---|---|---|
| MIG-001 | funzionalità correnti e requisiti utente | matrice parità | nessuna funzione obbligatoria persa | UNVERIFIED |
| MIG-002 | struttura architetturale | traceability per ogni area | ogni area ha sorgenti, requisiti, target e test | UNVERIFIED |
| MIG-003 | modifiche a requisiti/design/codice/test | matrice generale aggiornata | review bidirezionale in ogni PR | UNVERIFIED |

## Procedura per ogni area

1. Fissare il commit Bash di riferimento.
2. Enumerare file, funzioni, variabili, chiavi, comandi e side effect.
3. Assegnare ID requisito stabili.
4. Definire comportamento osservabile e criteri di accettazione.
5. Collegare requisito a documento architetturale e modulo Python.
6. Definire test e fixture prima o insieme all'implementazione.
7. Implementare senza eliminare la baseline.
8. Eseguire test e archiviare evidenza con commit e ambiente.
9. Aggiornare stato e riferimenti nella matrice generale e locale.
10. Ottenere review prima di dichiarare l'area completata.

## Gate per dismettere Bash

Non è sufficiente che il nuovo launcher avvii una VM. Occorre che tutte le tracce obbligatorie siano VERIFIED, oppure DEPRECATED con decisione approvata. Le voci hardware non verificabili devono essere esplicitamente BLOCKED con piano di test manuale; non possono essere presentate come parità completa.
