# Stato della repository pubblica e integrazione

**Ultimo aggiornamento:** 2026-12-27  
**Repository:** [Dave2K/qemu-launch](https://github.com/Dave2K/qemu-launch)  
**Branch integrato:** `fix/runtime-lifecycle-safety`  
**PR:** [#2](https://github.com/Dave2K/qemu-launch/pull/2)  
**Merge commit:** `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`

Questo documento registra fatti osservati tramite le API pubbliche GitHub e le azioni di manutenzione eseguite. Non è una certificazione di sicurezza né un audit completo della cronologia Git.

## 1. Stato GitHub osservato

| Elemento | Risultato |
|---|---|
| Visibilità | Public |
| Repository archiviata | No |
| Branch predefinito | `main` |
| HEAD `main` dopo il merge | `70eb4e6417c3536631a616b7bd7cb80f6eda9c33` |
| Branch di lavoro integrato | `fix/runtime-lifecycle-safety` |
| Commit del branch integrato | `ea361cb95e34185a0414fdf6d9d5a753e380e719` |
| Pull request | #2, chiusa e merged |
| Branch protetti | Nessuno dei quattro branch elencati risulta protetto |
| Licenza GitHub | Il metadato repository non dichiara una licenza |
| Workflow CI | `.github/workflows/validate-shell.yml` |
| `comportamento.md` | Non trovato nel tree ricorsivo del branch analizzato |

Prima del merge il branch di lavoro era 530 commit avanti e 0 indietro rispetto a `main`. Il merge commit ha integrato il branch in `main`; il branch di lavoro conserva la propria punta precedente al merge e risulta quindi indietro di un solo merge commit.

La repository espone pubblicamente codice, documentazione e cronologia. La visibilità pubblica non equivale a una licenza open source: la scelta e l'aggiunta di una licenza restano una decisione del titolare.

## 2. Pull request

La PR [#2](https://github.com/Dave2K/qemu-launch/pull/2) ha integrato `fix/runtime-lifecycle-safety` in `main`.

- Stato finale: **merged**.
- Metodo: merge commit.
- Commit integrato: `ea361cb95e34185a0414fdf6d9d5a753e380e719`.
- Merge commit: `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`.
- Diff GitHub: 192 file, 14.647 aggiunte e 481 rimozioni.

La PR #1, draft e proveniente da `fix/phase1-stabilization`, era una linea distinta ed è stata lasciata intatta.

## 3. Controlli automatizzati

È stato aggiunto `.github/workflows/validate-shell.yml`, attivo su push al branch principale e di lavoro e su pull request verso `main`. Esegue `tests/run_linux_suite.sh`.

**Esito sul commit della PR:** successo, workflow run #130 (evento `pull_request`).

Risultati riportati dal runner:
- 45 script Bash verificati con `bash -n`;
- 4 file Python compilati;
- 7 test Bash superati;
- test unitari Python: saltati perché non presenti;
- `git diff --check`: superato.

Il workflow non avvia QEMU/KVM e non verifica passthrough PCI/USB, firmware, GPU, HugePages o accesso reale a dispositivi host. L'esito verde non equivale quindi a una validazione runtime completa.

## 4. Attività di governance ancora aperte

- Scegliere e aggiungere una licenza appropriata.
- Valutare protezione di `main` e regole per le pull request.
- Valutare `SECURITY.md` e una procedura per la segnalazione privata delle vulnerabilità.
- Effettuare una scansione dedicata della cronologia Git per segreti e dati personali; la sola ricerca nei file correnti non sarebbe sufficiente.
- Decidere se `main` debba restare la linea di rilascio o se serva una diversa politica di branch.
- Valutare se riallineare/eliminare il branch di lavoro dopo il merge, secondo la politica Git adottata.

Queste attività non sono state considerate completate dal merge.

## 5. Provenienza e limiti

I dati relativi a visibilità, branch, commit, PR e workflow sono fotografie al momento della verifica GitHub del 2026-12-27. Devono essere aggiornati se cambiano repository, branch o impostazioni.

L'assenza di `comportamento.md` è riferita al tree ricorsivo del branch analizzato; non prova l'assenza di un documento omonimo in una copia locale o in una Library esterna alla repository.
