# Stato della repository pubblica e integrazione

**Verifica:** 2026-12-27  
**Repository:** [Dave2K/qemu-launch](https://github.com/Dave2K/qemu-launch)  
**Branch analizzato:** `fix/runtime-lifecycle-safety`  
**Commit di riferimento:** `3ae66ff3be2220de0755ad929be7600608574eb3`

Questo documento registra fatti osservati tramite le API pubbliche GitHub e le azioni di manutenzione pianificate. Non è una certificazione di sicurezza né un audit completo della cronologia Git.

## 1. Stato GitHub osservato

| Elemento | Risultato |
|---|---|
| Visibilità | Public |
| Repository archiviata | No |
| Branch predefinito | `main` |
| HEAD `main` | `da3c150bc1cd041e46e1e79003bb1ec271099034` |
| HEAD `fix/runtime-lifecycle-safety` | `3ae66ff3be2220de0755ad929be7600608574eb3` |
| Relazione tra branch | Il branch di lavoro è 530 commit avanti e 0 indietro rispetto a `main` |
| Branch protetti | Nessuno dei quattro branch elencati risulta protetto |
| Licenza GitHub | Il metadato repository non dichiara una licenza |
| Workflow nel tree analizzato | Nessun file `.github/workflows/` presente |
| `comportamento.md` | Non trovato nel tree ricorsivo del branch analizzato |

La repository espone pubblicamente codice, documentazione e cronologia. La visibilità pubblica non equivale a una licenza open source: la scelta e l'aggiunta di una licenza restano una decisione del titolare.

## 2. Pull request preesistente

Al momento della verifica risultava aperta la PR #1, in stato draft, da `fix/phase1-stabilization` verso `main`. È una linea distinta dal branch `fix/runtime-lifecycle-safety`; non viene modificata né chiusa da questa attività.

Il confronto GitHub tra `main` e `fix/runtime-lifecycle-safety` indica 530 commit in avanti e nessun commit di `main` non presente nel branch di lavoro. Ciò rende il branch candidato tecnicamente integrabile, ma non dimostra da solo che ogni modifica sia pronta per il rilascio.

## 3. Controlli automatizzati

Il branch analizzato non conteneva workflow GitHub Actions. L'aggiunta di `.github/workflows/validate-shell.yml` introduce un controllo per push e pull request verso `main`, che esegue il runner `tests/run_linux_suite.sh`.

La suite comprende:
- verifica della presenza di Bash e Python 3;
- `bash -n` su tutti gli script Bash;
- compilazione dei file Python senza scrivere bytecode nella repository;
- esecuzione dei test Bash;
- eventuali test unitari Python;
- controllo whitespace del diff.

Limiti:
- il workflow non avvia QEMU/KVM;
- non verifica passthrough PCI/USB, firmware, GPU, HugePages o accesso reale a dispositivi host;
- non dimostra compatibilità con ogni versione QEMU o distribuzione;
- il risultato deve essere letto sul commit esatto della PR, non dedotto da esecuzioni precedenti.

## 4. Criteri per l'integrazione in main

Prima del merge:
1. verificare che la PR punti da `fix/runtime-lifecycle-safety` a `main`;
2. controllare il diff completo e l'assenza di modifiche accidentali;
3. attendere il completamento del workflow sullo SHA della PR;
4. risolvere eventuali fallimenti, senza disabilitare o aggirare i test;
5. verificare che il branch non sia cambiato tra review e merge;
6. eseguire il merge solo dopo esito accettabile dei controlli.

Il merge integra il contenuto del branch, non modifica automaticamente il branch predefinito né protegge i branch.

## 5. Attività di governance ancora aperte

- Scegliere e aggiungere una licenza appropriata.
- Valutare protezione di `main` e regole per le pull request.
- Valutare `SECURITY.md` e una procedura per la segnalazione privata delle vulnerabilità.
- Effettuare una scansione dedicata della cronologia Git per segreti e dati personali; la sola ricerca nei file correnti non sarebbe sufficiente.
- Decidere se `main` debba restare la linea di rilascio o se serva una diversa politica di branch.

Queste attività non vengono considerate completate dal solo merge.

## 6. Provenienza e limiti

I dati relativi a visibilità, branch, commit, PR e workflow sono fotografie al momento della verifica GitHub del 2026-12-27. Devono essere aggiornati se cambiano repository, branch o impostazioni.

L'assenza di `comportamento.md` è riferita al tree ricorsivo del branch analizzato; non prova l'assenza di un documento omonimo in una copia locale o in una Library esterna alla repository.
