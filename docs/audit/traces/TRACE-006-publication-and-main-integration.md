# TRACE-006 — Pubblicazione e integrazione controllata in main

## Identificazione

- **ID:** TRACE-006
- **Titolo:** Preparare la repository pubblica e integrare il branch di lavoro in main
- **Data registrazione:** 2026-12-27
- **Inizio effettivo:** 2026-12-27
- **Conclusione:** Non concluso
- **Stato:** In lavorazione
- **Ultimo aggiornamento:** 2026-12-27
- **Branch di lavoro:** `fix/runtime-lifecycle-safety`
- **Commit iniziale verificato:** `3ae66ff3be2220de0755ad929be7600608574eb3`

## Obiettivo

Documentare lo stato pubblico della repository, introdurre controlli automatici ripetibili, verificare il diff e integrare il branch in `main` solo dopo aver controllato l'esito dei test sul commit effettivamente proposto.

## Ambito

- Visibilità, branch, commit, pull request e configurazione Actions osservabili tramite GitHub.
- Ricerca di `comportamento.md` nel tree remoto.
- Documentazione dei limiti e dei rischi residui.
- Workflow CI per la suite Linux già presente.
- Revisione del diff e merge controllato.

## Esclusioni e vincoli

- Nessuna modifica funzionale applicativa è autorizzata da questa TRACE.
- Nessuna procedura host-invasive (VFIO, IOMMU, GRUB, initramfs, modprobe/udev) deve essere eseguita.
- Nessun segreto va pubblicato o copiato nella documentazione.
- Non scegliere una licenza per conto del titolare.
- Non dichiarare test superati finché il workflow relativo allo SHA della PR non è completato.

## Criteri di completamento

1. Stato repository e differenza branch documentati con SHA verificabili.
2. CI attiva e workflow completato con esito accettabile sul commit della PR.
3. Diff della PR esaminato; nessun file o cambiamento estraneo non spiegato.
4. PR corretta e merge in `main` confermato da GitHub.
5. SHA del merge e stato finale dei branch registrati.

## Cronologia

| Data (UTC) | Evento |
|---|---|
| 2026-12-27 | Verificata repository pubblica e non archiviata; `main` è il branch predefinito. Il branch `fix/runtime-lifecycle-safety` è 530 commit avanti e 0 indietro rispetto a `main`. |
| 2026-12-27 | Tree ricorsivo del branch: 219 file, nessun `comportamento.md`, nessun workflow `.github/workflows/`. Nessuno dei quattro branch elencati risulta protetto. |
| 2026-12-27 | Rilevata PR #1 draft da `fix/phase1-stabilization` verso `main`; mantenuta intatta perché distinta da questa integrazione. |
| 2026-12-27 | Aggiunti il documento di stato pubblico, la TRACE e il workflow di validazione; corretti i riferimenti alle guide QEMU storiche nel README per evitare link a file non presenti in `docs/`. |
| 2026-12-27 | In attesa di commit, workflow CI, revisione finale del diff, PR dedicata e merge. |

## Risultato finale

Non concluso. Nessun merge è stato eseguito al momento dell'apertura di questa TRACE.

## Riferimenti

- [Stato della repository pubblica](../../repository-publication.md)
- [Indice documentazione](../../README.md)
- [Registro generale lavori](../WORKS.md)
- [Suite Linux](../../../tests/run_linux_suite.sh)
- [Workflow di validazione](../../../.github/workflows/validate-shell.yml)
