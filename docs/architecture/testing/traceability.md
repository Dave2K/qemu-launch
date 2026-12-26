# Tracciabilità — Test e qualità

> Baseline da verificare.

| Requisito | Sorgente Bash/test da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| TEST-001 | `tests/`, `script-test/`, CI | suite, casi e copertura funzionale | `tests/unit/`, `integration/`, `system/` | mapping ogni requisito → test | UNVERIFIED |
| TEST-002 | script di test e report | asserzioni, exit code e fixture | test Python corrispondenti | identificare test orfani | UNVERIFIED |
| TEST-003 | workflow e script di build | ambiente, dipendenze e setup | CI Python | pipeline riproducibile | UNVERIFIED |
| TEST-004 | report e logging correnti | formati, livelli e diagnosi | fixture/report standard | report con commit e ambiente | UNVERIFIED |
| TEST-005 | suite lifecycle e hardware | prerequisiti e condizioni BLOCKED | marker pytest e report | BLOCKED distinto da PASS | UNVERIFIED |
| TEST-006 | script passthrough e test host | privilegi ed effetti collaterali | test isolati/manuali | nessuna modifica host in CI | UNVERIFIED |
| TEST-007 | `script-test/` | classificazione strumenti diagnostici, esperimenti e utility | `tests/` o strumenti di sviluppo, secondo esito audit | inventario con owner e decisione | UNVERIFIED |

## Inventario test

Ogni test corrente deve essere classificato: unit, integration, system, manual, diagnostica oppure esperimento. Registrare cosa verifica davvero, prerequisiti, side effect, timeout, output e criterio PASS/FAIL/BLOCKED. Non promuovere automaticamente gli script di `script-test/` a test di regressione.
