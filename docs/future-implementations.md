# Implementazioni future

Questo documento raccoglie le funzionalità pianificate ma non ancora implementate in Qemu Launch. Non implica che le attività siano già disponibili.

## Priorità

### 1. Gestore multi-VM testuale

**Stato:** pianificato; non iniziare finché non è concluso il lavoro prioritario sull'autosize SPICE della VM Ubuntu 26.04 Desktop.

Realizzare un entry point indipendente da `launch.sh`, indicativamente `vm-manager.sh`, con un'interfaccia a menu testuale (TUI/CLI interattiva).

Funzioni previste:

- individuare e mostrare le configurazioni VM disponibili;
- mostrare lo stato reale di ciascuna VM (spenta, in esecuzione, stato non verificabile);
- selezionare una VM e avviarla usando il flusso di avvio già esistente;
- richiedere lo shutdown del guest e gestire l'arresto QEMU in sicurezza;
- aprire o riaprire Remote Viewer per una VM attiva;
- creare una nuova configurazione VM a partire da modelli e validarla prima dell'uso;
- predisporre o creare i dischi virtuali, senza sovrascrivere dati esistenti;
- eliminare una VM solo dopo aver verificato che sia spenta e dopo una conferma esplicita, distinguendo configurazione, dischi, firmware e stato TPM.

### 2. Architettura del gestore

Il gestore dovrà riutilizzare i moduli e i controlli esistenti, evitando di duplicare la logica di lifecycle.

Requisiti progettuali:

- separare inventario/configurazione, lifecycle QEMU, storage e interfaccia utente;
- mantenere `launch.sh` come entry point di avvio compatibile con l'uso attuale;
- non assumere che ogni file presente nelle directory VM appartenga alla stessa macchina: usare riferimenti espliciti dalla configurazione;
- validare l'identità dei processi prima di considerarli attivi o inviare segnali;
- non cancellare mai dischi o dati persistenti durante una normale operazione di shutdown/cleanup;
- prevedere modalità di sola lettura per inventario e stato;
- rendere le operazioni distruttive esplicite, riepilogando esattamente i percorsi coinvolti prima della conferma.

### 3. Interfaccia grafica

**Stato: non pianificata.**

Non è prevista, al momento, la realizzazione di un gestore grafico. La roadmap riguarda esclusivamente il gestore testuale. Un'eventuale interfaccia grafica richiederebbe una decisione e una pianificazione separate; non deve essere sviluppata come parte di questa attività.

## Ordine di lavoro

1. Completare la diagnosi e la correzione dell'autosize nella VM Ubuntu 26.04 Desktop: vedere [AUTOSIZE_TRACKING.md](../AUTOSIZE_TRACKING.md).
2. Progettare e implementare il gestore multi-VM testuale.
3. Aggiungere test automatici per inventario, stato, validazione configurazioni e protezioni delle operazioni distruttive.
4. Eseguire prove runtime controllate sulle VM, senza includere l'eliminazione di dati reali nei test automatici.

## Fuori ambito

- Gestore grafico.
- Modifiche non necessarie a `launch.sh` per introdurre il menu.
- Cancellazione automatica di dischi, NVRAM/UEFI o stato TPM.
- Avvio, arresto o eliminazione di VM reali durante test automatici.
