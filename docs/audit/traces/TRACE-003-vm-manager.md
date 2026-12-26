# TRACE-003 — Gestore multi-VM testuale

## Identificazione

- **ID:** TRACE-003
- **Titolo:** Progettazione e realizzazione del gestore multi-VM testuale
- **Descrizione:** realizzare un entry point testuale indipendente da `launch.sh` per inventario, stato e operazioni esplicite sulle VM, riutilizzando i controlli di lifecycle esistenti.
- **Data apertura:** 2026-12-26 11:14 UTC (registrazione nel nuovo registro).
- **Data inizio effettivo:** Non iniziato.
- **Data conclusione:** Non concluso.
- **Stato:** Da iniziare.
- **Motivo dello stato:** attività definita e pianificata, ma subordinata alla conclusione del lavoro prioritario sull'autosize SPICE.
- **Ultimo aggiornamento:** 2026-12-26 11:14 UTC.

## Obiettivo

Progettare e realizzare un gestore multi-VM testuale che consenta di individuare configurazioni, mostrare lo stato reale delle VM e invocare operazioni controllate senza duplicare la logica di lifecycle.

## Ambito previsto

- Individuare e mostrare le configurazioni VM disponibili.
- Mostrare lo stato reale: spenta, in esecuzione o non verificabile.
- Selezionare e avviare una VM attraverso il flusso esistente.
- Richiedere lo shutdown del guest e gestire l'arresto QEMU in sicurezza.
- Aprire o riaprire Remote Viewer per una VM attiva.
- Creare e validare configurazioni da modelli.
- Predisporre o creare dischi senza sovrascrivere dati esistenti.
- Consentire eliminazioni solo dopo verifica dello stato e conferma esplicita, distinguendo configurazione, dischi, firmware e stato TPM.

## Fuori ambito e vincoli

- Interfaccia grafica: non pianificata.
- Modifiche non necessarie a `launch.sh` per introdurre il menu.
- Cancellazione automatica di dischi, NVRAM/UEFI o stato TPM.
- Avvio, arresto o eliminazione di VM reali nei test automatici.
- Non assumere che tutti i file presenti nelle directory VM appartengano alla stessa macchina.
- Non inviare segnali a processi senza averne verificato l'identità.
- Le operazioni distruttive devono mostrare i percorsi coinvolti e richiedere conferma esplicita.

## Criteri di avvio

- TRACE-001 conclusa e autosize SPICE risolto o formalmente chiuso con decisione esplicita.
- Architettura e responsabilità del gestore definite.
- Contratti con il lifecycle esistente identificati.
- Strategia di test automatici e prove runtime controllate definita.

## Criteri di completamento

- Inventario e rilevamento stato verificati.
- Operazioni di lifecycle integrate senza duplicazione.
- Validazione configurazioni e protezioni delle operazioni distruttive testate.
- Test automatici privi di avvio/arresto/eliminazione di VM reali.
- Prove runtime controllate documentate.
- Limiti e comportamenti non supportati dichiarati.

## Dipendenze e impedimenti

- Dipendenza bloccante: completamento di TRACE-001.
- Disponibilità dei contratti e dei controlli di lifecycle correnti.
- Necessità di definire interfacce e test prima dell'implementazione.

## Cronologia

| Data/ora UTC | Evento |
|---|---|
| 2026-12-26 11:14 | Registrato il lavoro sulla base di [future-implementations.md](../../future-implementations.md). L'attività non risulta avviata. |
| 2026-12-26 11:14 | Stato iniziale **Da iniziare**; avvio subordinato alla conclusione di TRACE-001. |

## Risultato finale

Non concluso.

## Riferimenti

- [Documento originario delle implementazioni future](../../future-implementations.md)
- [Registro generale dei lavori](../WORKS.md)
- [TRACE-001 — Autosize SPICE](TRACE-001-autosize-spice.md)
