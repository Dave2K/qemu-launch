# TRACE-002 — Audit tecnico della repository Bash

## Identificazione

- **ID:** TRACE-002
- **Titolo:** Completamento dell'audit tecnico della repository Bash
- **Descrizione:** ricostruire in modo verificabile struttura, comportamento, dipendenze, configurazione, side effect e lifecycle dell'implementazione Bash, per fornire una baseline alla progettazione e migrazione Python.
- **Data apertura:** non ricostruibile dalle evidenze disponibili.
- **Data inizio effettivo:** non ricostruibile dalle evidenze disponibili; la documentazione attesta che il lavoro è già stato avviato.
- **Data conclusione:** Non concluso.
- **Stato:** In corso.
- **Motivo dello stato:** esistono baseline, mappa sorgenti, piano, inventari iniziali e prime schede; l'analisi puntuale e le verifiche richieste dal piano non risultano completate.
- **Ultimo aggiornamento:** 2026-12-26 11:14 UTC.

## Obiettivo

Produrre una descrizione verificata dell'implementazione Bash, collegando ogni comportamento rilevante a requisiti, componenti target e criteri di verifica, prima di autorizzare la progettazione dettagliata o la sostituzione delle responsabilità legacy.

## Ambito

- Inventario dei file e classificazione delle aree.
- Entry point, parsing, lifecycle, segnali, trap e cleanup.
- Funzioni, chiamanti, variabili globali e dipendenze.
- Parametri di configurazione, default, tipi e vincoli.
- Builder QEMU e dispositivi.
- Comandi esterni, processi, privilegi ed effetti collaterali.
- Strumenti, script di test e procedure host.
- Baseline dei test e tracciabilità bidirezionale.

## Fuori ambito e vincoli

- Non eseguire procedure che modificano il sistema host.
- Non eseguire file di configurazione Bash come codice per importarli.
- Non dichiarare verificato un comportamento sulla sola base di una scansione statica.
- Non rimuovere o classificare come obsoleto codice senza averne compreso gli effetti.
- La documentazione architetturale Python non costituisce prova di parità funzionale.

## Criteri di completamento

L'audit sarà completato quando tutti i criteri elencati in [docs/audit/README.md](../README.md) e nel [piano operativo](../plan.md) saranno soddisfatti, le incertezze saranno esplicitate e gli elementi non verificabili resteranno marcati BLOCKED o UNVERIFIED.

## Dipendenze e impedimenti

- Accesso alla baseline sorgente e ai commit confrontabili.
- Disponibilità di un ambiente Linux controllato per le verifiche che richiedono runtime.
- Evidenze riproducibili per i comportamenti dipendenti da hardware o privilegi.

## Baseline

- Repository: `Dave2K/qemu-launch`.
- Commit sorgente dichiarato in [docs/audit/README.md](../README.md): `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`.
- Branch di baseline dichiarato: `docs/python-migration-blueprint`.
- Branch in cui è mantenuta questa TRACE: `fix/runtime-lifecycle-safety`.

## Cronologia

| Data/ora UTC | Evento |
|---|---|
| 2026-12-26 11:14 | Creata la TRACE per rendere esplicito il lavoro di audit già documentato. Non è stata attribuita una data di apertura storica perché non disponibile nelle evidenze consultate. |
| 2026-12-26 11:14 | Stato registrato come **In corso**: la fase è avviata, ma restano attività di analisi e verifica aperte. |

## Risultato finale

Non concluso.

## Riferimenti

- [Standard e organizzazione dell'audit](../README.md)
- [Registro generale dei lavori](../WORKS.md)
- [Piano operativo](../plan.md)
- [Mappa dei sorgenti](../source-map.md)
- [Tracciabilità generale architetturale](../../architecture/traceability.md)
