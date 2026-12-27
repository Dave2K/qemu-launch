# TRACE-006 — Pubblicazione e integrazione controllata in main

## Identificazione

- **ID:** TRACE-006
- **Titolo:** Preparare la repository pubblica e integrare il branch di lavoro in main
- **Data registrazione:** 2026-12-27
- **Inizio effettivo:** 2026-12-27
- **Conclusione:** 2026-12-27
- **Stato:** Concluso
- **Ultimo aggiornamento:** 2026-12-27 (verifica PR #1 e confronto dei branch)
- **HEAD `main` verificato prima di questo aggiornamento:** `8e9b0059bc554441c6131c55387e869f1dae5fc3`
- **Branch integrato nella PR #2:** `fix/runtime-lifecycle-safety`
- **Commit integrato:** `ea361cb95e34185a0414fdf6d9d5a753e380e719`
- **Pull request integrata:** [#2](https://github.com/Dave2K/qemu-launch/pull/2)
- **Merge commit PR #2:** `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`
- **Pull request #1:** [chiusa senza merge perché superata](https://github.com/Dave2K/qemu-launch/pull/1)

## Obiettivo

Documentare lo stato pubblico della repository, introdurre controlli automatici ripetibili, verificare i controlli sul commit proposto e integrare il branch autorizzato in `main`.

## Ambito

- Visibilità, branch, commit, pull request e configurazione Actions osservabili tramite GitHub.
- Ricerca di `comportamento.md` nel tree remoto.
- Documentazione dei limiti e dei rischi residui.
- Workflow CI per la suite Linux già presente.
- Revisione del riepilogo diff e merge controllato.

## Esclusioni e vincoli

- Nessuna modifica funzionale applicativa è stata introdotta dalla TRACE-006.
- Nessuna procedura host-invasive (VFIO, IOMMU, GRUB, initramfs, modprobe/udev) è stata eseguita.
- Nessun segreto è stato copiato nella documentazione.
- Non è stata scelta una licenza per conto del titolare.
- La CI non è considerata una validazione runtime QEMU/KVM.

## Criteri e risultato

1. Stato repository e differenza branch documentati con SHA verificabili: **completato**.
2. CI attiva e workflow completato con esito positivo sul commit della PR #2: **completato**.
3. Riepilogo del diff GitHub della PR #2 esaminato; il diff comprendeva 192 file, 14.647 aggiunte e 481 rimozioni. Non viene dichiarata una review manuale riga per riga di tutti i cambiamenti storici: l'audit tecnico dettagliato resta in TRACE-005.
4. PR #2 merged in `main`: **completato**.
5. SHA del merge registrato e branch remoto verificato: **completato**.
6. PR #1 ricontrollata rispetto all'attuale `main`: **chiusa senza merge perché superata**. Il solo commit esclusivo del branch PR rimuove il workflow CI; le modifiche precedenti risultano già nella storia condivisa con `main`.

## Cronologia

| Data (UTC) | Evento |
|---|---|
| 2026-12-27 | Verificata repository pubblica e non archiviata; `main` è il branch predefinito. Il branch `fix/runtime-lifecycle-safety` è stato integrato tramite PR #2. |
| 2026-12-27 | Tree ricorsivo del branch analizzato: nessun `comportamento.md`. Nessuno dei quattro branch elencati risulta protetto. |
| 2026-12-27 | Rilevata PR #1 draft da `fix/phase1-stabilization` verso `main`; inizialmente mantenuta separata dalla PR #2. |
| 2026-12-27 | Aggiunti il documento di stato pubblico, la TRACE e il workflow di validazione; corretti i riferimenti alle guide QEMU storiche nel README. |
| 2026-12-27 | Workflow #130 su evento pull_request completato con successo: 45 script Bash, 4 file Python compilati, 7 test Bash superati; test Python assenti. |
| 2026-12-27 | PR #2 merged in `main`; merge commit `70eb4e6417c3536631a616b7bd7cb80f6eda9c33`. |
| 2026-12-27 | Verifica successiva: `main` puntava a `563488f8962e7bc362094554da5f78bd75c6e491`; PR #1 risultava ancora draft. Le voci di governance sono state classificate come opzioni, non prerequisiti. |
| 2026-12-27 | Nuovo confronto tra il commit comune `02d117e92b71262c6f3ec5469af1d58f8714524f), il branch PR `ec2dc700aacfbbc56596083dbeda01df1651b70c` e `main` `8e9b0059bc554441c6131c55387e869f1dae5fc3`: il branch PR è 1 commit avanti e 484 indietro; il solo commit esclusivo elimina `.github/workflows/validate-shell.yml`. |
| 2026-12-27 | Verificato che il workflow CI è presente su `main`; il run push sul commit `8e9b0059bc554441c6131c55387e869f1dae5fc3` è completato con successo, incluso il job Linux syntax and test suite. |
| 2026-12-27 | PR #1 resa non-Draft per il tentativo di merge, poi chiusa senza merge dopo il rifiuto GitHub per conflitti e il confronto che ha dimostrato che le modifiche precedenti erano già condivise e il delta residuo rimuoveva la CI. |

## Risultato finale

L'integrazione autorizzata della PR #2 è conclusa. La PR #1 non deve essere integrata: il suo unico commit esclusivo elimina il workflow di validazione, mentre le modifiche precedenti sono già nella storia comune con `main`. È stata chiusa come superata senza modificare `main` né rimuovere la CI.

Alla verifica del 2026-12-27, `main` puntava a `8e9b0059bc554441c6131c55387e869f1dae5fc3`; il workflow push su tale commit risultava verde. La fotografia aggiornata di branch, PR, workflow e governance è in [repository-publication.md](../../repository-publication.md). L'audit tecnico TRACE-005 prosegue indipendentemente.

## Riferimenti

- [Stato della repository pubblica](../../repository-publication.md)
- [Indice documentazione](../../README.md)
- [Registro generale lavori](../WORKS.md)
- [Suite Linux](../../../tests/run_linux_suite.sh)
- [Workflow di validazione](../../../.github/workflows/validate-shell.yml)
