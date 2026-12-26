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

## Architettura e requisiti progettuali

- Separare inventario/configurazione, lifecycle QEMU, storage e interfaccia utente.
- Riutilizzare moduli e controlli esistenti, evitando di duplicare la logica di lifecycle.
- Mantenere `launch.sh` come entry point di avvio compatibile con l'uso attuale.
- Usare riferimenti espliciti dalla configurazione per associare file e risorse alla VM; non dedurre l'appartenenza dalla sola directory.
- Validare l'identità dei processi prima di considerarli attivi o inviare segnali.
- Non cancellare dischi o dati persistenti durante una normale operazione di shutdown/cleanup.
- Prevedere modalità di sola lettura per inventario e stato.
- Rendere le operazioni distruttive esplicite, riepilogando i percorsi coinvolti prima della conferma.

## Ordine di realizzazione previsto

1. Completare la diagnosi e la correzione dell'autosize nella VM Ubuntu 26.04 Desktop (TRACE-001).
2. Progettare e implementare il gestore multi-VM testuale.
3. Aggiungere test automatici per inventario, stato, validazione configurazioni e protezioni delle operazioni distruttive.
4. Eseguire prove runtime controllate sulle VM, senza includere l'eliminazione di dati reali nei test automatici.

## Fuori ambito e vincoli

- Interfaccia grafica: non pianificata. Un'eventuale GUI richiederà una decisione e una pianificazione separate.
- Modifiche non necessarie a `launch.sh` per introdurre il menu.
- Cancellazione automatica di dischi, NVRAM/UEFI o stato TPM.
- Avvio, arresto o eliminazione di VM reali nei test automatici.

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
| 2026-12-26 11:14 | Registrato il lavoro sulla base del documento di roadmap preesistente. L'attività non risulta avviata. |
| 2026-12-26 11:14 | Stato iniziale **Da iniziare**; avvio subordinato alla conclusione di TRACE-001. |
| 2026-12-26 11:14 | Trasferiti in questa TRACE anche requisiti architetturali, ordine di realizzazione e vincoli della roadmap precedente. Il documento separato è stato rimosso dopo la migrazione dei contenuti; WORKS è ora il registro unico. |

## Risultato finale

Non concluso.

## Riferimenti

- [Registro generale dei lavori](../WORKS.md)
- [TRACE-001 — Autosize SPICE](TRACE-001-autosize-spice.md)
- [Standard e organizzazione dell'audit](../README.md)
