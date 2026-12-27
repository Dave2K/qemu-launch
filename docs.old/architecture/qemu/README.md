# Integrazione QEMU

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Responsabilità

Il package `qemu` è l'unico responsabile della traduzione del modello VM in invocazioni QEMU e dell'interazione con il processo e il monitor.

Componenti concettuali:
- builder degli argomenti globali;
- builder per macchina, CPU, memoria, firmware, grafica, audio e input;
- traduttori per le descrizioni dei dispositivi;
- processo QEMU e raccolta stdout/stderr;
- PID/session identity e verifica dell'avvio;
- client QMP e gestione eventi;
- diagnostica e interrogazione dello stato.

## Costruzione degli argomenti

- Rappresentare gli argomenti come lista ordinata di stringhe, non come una singola command line concatenata.
- Preservare ordine, ripetizioni e dipendenze semantiche degli argomenti QEMU.
- Ogni builder deve avere input tipizzati, output deterministico e test dedicati.
- Separare argomenti di avvio, configurazione dei device e operazioni runtime.
- Non scrivere file di debug come `qemu_args.txt` come requisito funzionale per avviare la VM; la necessità e la destinazione di tale artefatto devono essere decise separatamente.
- Conservare un modo verboso per mostrare il comando effettivo, con redazione di eventuali segreti.

## QMP

Preferire QMP per le operazioni macchina automatizzabili e per le query strutturate, invece di analizzare output testuale HMP quando esiste un comando QMP equivalente.

Il client deve:
- gestire handshake e capability negotiation;
- associare risposte ai comandi;
- distinguere eventi asincroni dalle risposte;
- gestire errori QMP e timeout;
- riconnettersi o dichiarare la sessione non disponibile senza assumere che QEMU sia terminato;
- esporre API di dominio, non JSON QMP grezzo all'interfaccia.

HMP può restare come fallback per comandi non disponibili via QMP, ma ogni uso deve essere motivato e testato.

## Compatibilità

Registrare la versione minima e le versioni QEMU testate. Verificare disponibilità delle opzioni e dei comandi QMP in base alla versione effettivamente installata. Non assumere che tutte le build QEMU includano SPICE, VFIO o le stesse feature.

## Criteri di accettazione

Snapshot test degli argomenti per le configurazioni correnti; test QMP con server finto; test reali su QEMU per query, shutdown, reset, hotplug USB e monitoraggio.
