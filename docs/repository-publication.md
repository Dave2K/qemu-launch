# Stato della repository pubblica e integrazione

**Ultimo aggiornamento:** 2026-12-27  
**Repository:** [Dave2K/qemu-launch](https://github.com/Dave2K/qemu-launch)  
**Branch predefinito:** `main`  
**HEAD `main` verificato:** `8e9b0059bc554441c6131c55387e869f1dae5fc3`  
**Branch integrato tramite PR #2:** `fix/runtime-lifecycle-safety`  
**Merge commit PR #2:** `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`

Questo documento registra fatti osservati tramite le API pubbliche GitHub e le azioni di manutenzione eseguite. Non è una certificazione di sicurezza né un audit completo della cronologia Git.

## 1. Stato GitHub osservato

| Elemento | Risultato |
|---|---|
| Visibilità | Public |
| Repository archiviata | No |
| Branch predefinito | `main` |
| HEAD `main` alla verifica | `8e9b0059bc554441c6131c55387e869f1dae5fc3` |
| Branch integrato nella PR #2 | `fix/runtime-lifecycle-safety` |
| Commit integrato | `ea361cb95e34185a0414fdf6d9d5a753e380e719` |
| Merge commit PR #2 | `70eb4e6417c3536631a616b7bd7cb80f6eda9c33` |
| Branch esistenti | 4: `main`, `fix/runtime-lifecycle-safety`, `fix/phase1-stabilization`, `docs/python-migration-blueprint` |
| Branch protetti | Nessuno dei quattro branch risulta protetto |
| Licenza GitHub | Il metadato repository non dichiara una licenza |
| Workflow CI | `.github/workflows/validate-shell.yml`, presente su `main` |
| `comportamento.md` | Non trovato nel tree ricorsivo di `main` (283 voci restituite dal tree API) |

La repository espone pubblicamente codice, documentazione e cronologia. La visibilità pubblica non equivale a una licenza open source: la scelta e l'aggiunta di una licenza restano una decisione del titolare.

## 2. Pull request

### PR #2 — integrazione completata

La PR [#2](https://github.com/Dave2K/qemu-launch/pull/2) ha integrato `fix/runtime-lifecycle-safety` in `main`.

- Stato finale: **merged**.
- Metodo: merge commit.
- Commit integrato: `ea361cb95e34185a0414fdf6d9d5a753e380e719`.
- Merge commit: `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`.
- Diff GitHub: 192 file, 14.647 aggiunte e 481 rimozioni.

### PR #1 — chiusa come superata, senza merge

La PR [#1](https://github.com/Dave2K/qemu-launch/pull/1), proveniente da `fix/phase1-stabilization`, è **chiusa e non merged**.

Il confronto Git tra il commit comune `02d117e92b71262c6f3ec5469af1d58f8714524f`, il branch PR `ec2dc700aacfbbc56596083dbeda01df1651b70c` e `main` `8e9b0059bc554441c6131c55387e869f1dae5fc3` ha restituito:

- branch PR: 1 commit avanti e 484 commit indietro rispetto a `main`;
- unico commit esclusivo del branch PR: `ec2dc700aacfbbc56596083dbeda01df1651b70c`;
- messaggio del commit: `Remove GitHub Actions workflow as requested`;
- unico file modificato rispetto al commit comune: eliminazione di `.github/workflows/validate-shell.yml`.

Le modifiche precedenti della stabilizzazione sono già nella storia condivisa con `main`. Integrare la PR avrebbe quindi eliminato il workflow CI mantenuto nel branch principale, senza aggiungere le modifiche applicative già presenti. La PR è stata chiusa come superata; il branch remoto è stato conservato e non è stato forzato o riscritto.

## 3. Controlli automatizzati

Il workflow `.github/workflows/validate-shell.yml` è presente su `main`. Si attiva su push ai branch configurati e su pull request verso `main`; esegue `tests/run_linux_suite.sh`.

**Verifica sul commit `8e9b0059bc554441c6131c55387e869f1dae5fc3`:**

- GitHub Actions run ID: `52032108577`;
- evento: `push`;
- job `Linux syntax and test suite`: **completed / success**;
- step `Run Linux suite`: **success**.

La precedente esecuzione #130 sulla PR #2 aveva inoltre riportato 45 script Bash verificati con `bash -n`, 4 file Python compilati e 7 test Bash superati; test Python assenti.

Il workflow non avvia QEMU/KVM e non verifica passthrough PCI/USB, firmware, GPU, HugePages o accesso reale a dispositivi host. L'esito verde non equivale quindi a una validazione runtime completa.

## 4. Stato delle impostazioni e delle attività facoltative

Questi punti non sono decisioni necessarie per usare la repository o per considerare conclusa l'integrazione. Sono osservazioni e possibili interventi di governance; non bloccano il lavoro corrente.

| Tema | Stato verificato | Significato pratico |
|---|---|---|
| Licenza | Nessuna licenza dichiarata nei metadati GitHub | La pubblicazione è pubblica, ma non concede automaticamente una licenza open source. Aggiungerne una richiede che il titolare scelga i termini. |
| Protezione di `main` | Non attiva | Il branch può ricevere push diretti. È possibile attivare regole di protezione, ma non è un prerequisito tecnico del progetto. |
| `SECURITY.md` e segnalazioni private | Non verificati/presenti | Miglioramento consigliabile se il progetto vuole formalizzare la gestione delle vulnerabilità; non è una dipendenza del launcher. |
| Scansione della cronologia Git | Non eseguita in questa attività | Controllo di sicurezza distinto; non si può dedurre l'assenza di segreti dalla sola ispezione dei file correnti. |
| Politica dei branch | `main` è il branch predefinito; sono presenti altri tre branch | La politica di rilascio può restare quella attuale. Cambiarla è facoltativo. |
| PR #1 | Chiusa senza merge perché superata | Le modifiche funzionali sono già condivise con `main`; il solo commit esclusivo avrebbe rimosso la CI. |
| Branch `fix/phase1-stabilization` | Ancora presente al commit `ec2dc700...` | È conservato come riferimento storico; non va integrato nello stato attuale. |
| Branch `fix/runtime-lifecycle-safety` | Ancora presente al commit integrato `ea361cb...` | Non è necessario eliminarlo. La sua conservazione mantiene il riferimento al branch sorgente. |

**In sintesi:** non ci sono decisioni aperte che impediscano di proseguire su `main`. L'unica scelta con conseguenze legali per la distribuzione è l'eventuale licenza; le altre voci sono opzioni amministrative o controlli separati.

## 5. Provenienza e limiti

I dati relativi a visibilità, branch, commit, PR e workflow sono fotografie della verifica GitHub del 2026-12-27. Devono essere aggiornati se cambiano repository, branch o impostazioni.

L'assenza di `comportamento.md` è riferita al tree ricorsivo del branch `main` analizzato; non prova l'assenza di un documento omonimo in una copia locale o in una Library esterna alla repository.
