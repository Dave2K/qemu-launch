# TRACE-004 — Standardizzazione della documentazione

## Identificazione

- **ID:** TRACE-004
- **Titolo:** Definire e applicare gli standard documentali di qemu-launch
- **Descrizione:** rendere coerenti struttura, indici, stati, tracciabilità e convenzioni della documentazione senza trasformare contenuti non verificati in affermazioni tecniche definitive.
- **Data apertura/registrazione:** 2026-12-26 11:22 UTC
- **Data inizio effettivo:** 2026-12-26 11:22 UTC
- **Data conclusione:** Non concluso.
- **Stato:** In corso.
- **Motivo dello stato:** gli standard comuni, di audit e architetturali sono stati definiti e applicati in parte; restano da trattare le guide tecniche QEMU e da completare la review degli indici e dei contenuti.
- **Ultimo aggiornamento:** 2026-12-26 11:22 UTC.

## Obiettivo

Stabilire una documentazione navigabile, coerente e manutenibile, con una chiara separazione tra comportamento esistente, analisi, architettura target, decisioni approvate e lavori pianificati.

## Ambito

- Standard comuni di documentazione e indice generale.
- Standard di audit, registro WORKS, TRACE e archivio.
- Standard delle specifiche architetturali, ADR e tracciabilità.
- Coerenza dei metadati e degli identificatori tra matrici.
- Collegamenti interni e riferimenti ai documenti.
- Uniformità delle guide operative e tecniche, nei limiti delle decisioni concordate.

## Fuori ambito e vincoli

- Modifiche al codice applicativo.
- Dichiarare verificati comportamenti tecnici senza audit o test.
- Riscrivere opzioni QEMU o valori predefiniti senza una fonte/versione di riferimento.
- Eliminare documenti storici prima di averne trasferito e verificato i contenuti.

## Criteri di completamento

- Standard comuni e standard di area documentati.
- Gli indici principali descrivono correttamente le aree e i relativi collegamenti.
- Le matrici condividono identificatori coerenti e non ambigui.
- I link interni controllati risultano validi.
- I documenti non verificati sono etichettati come tali.
- Le guide tecniche hanno una classificazione concordata e uno stato di verifica esplicito.

## Dipendenze e decisioni da concordare

Le guide `bus_object.md`, `drive.md`, `nvme.md` e `comandi_vari.md` contengono riferimenti tecnici e comandi non ancora verificati sistematicamente rispetto a una versione QEMU dichiarata. Prima di riscriverle come documentazione autorevole, occorre decidere se mantenerle come note di riferimento oppure verificarle e aggiornarle contro le versioni QEMU supportate.

## Cronologia

| Data/ora UTC | Evento |
|---|---|
| 2026-12-26 11:22 | Registrato il lavoro di standardizzazione già avviato in questa sessione. Gli standard comuni, audit e architettura sono stati definiti e applicati in parte. |
| 2026-12-26 11:22 | Stato iniziale **In corso**: restano guide tecniche e verifiche documentali da completare. |

## Risultato finale

Non concluso.

## Riferimenti

- [Standard comuni](../../standards.md)
- [Indice generale](../../README.md)
- [Standard audit](../README.md)
- [Registro generale](../WORKS.md)
- [Standard architettura](../../architecture/README.md)
