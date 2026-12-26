# Interfacce utente

> Direzione: ACCEPTED (ADR-005), CLI/TUI prima della GUI.\n> Stato della specifica di dettaglio: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Principio

Le interfacce sono client del motore applicativo. Non devono contenere logica di lifecycle, costruzione di argomenti QEMU, accesso diretto a PID file o gestione autonoma dei servizi.

## Fasi

1. **CLI essenziale:** comandi espliciti per elencare, creare/importare, validare, avviare, arrestare, riavviare e rimuovere VM.
2. **TUI:** menu testuale per gestione delle VM e operazioni contestuali, riutilizzando gli stessi casi d'uso della CLI.
3. **GUI futura:** fuori dall'ambito della prima migrazione; dovrà usare gli stessi servizi applicativi.

## Requisiti

- Modalità non interattiva affidabile per script e task di sviluppo.
- Codici di uscita stabili e documentati.
- Due livelli di messaggistica: essenziale (OK/PASS/FAIL/BLOCKED e causa sintetica) e verboso (diagnostica completa).
- Nessun prompt di conferma bloccante in modalità non interattiva.
- Le azioni distruttive richiedono conferma in modalità interattiva o un'opzione esplicita nella CLI.
- L'interfaccia deve distinguere VM definita, VM avviata, VM arrestata e stato sconosciuto.
- Nessuna dipendenza obbligatoria da VS Code o da un terminale specifico.

## Gestione VM

Il futuro gestore dovrà operare sulle VM create/registrate da qemu-launch. Creazione e cancellazione devono essere distinte dalla rimozione dei soli metadati: la cancellazione del disco o di altri dati deve essere esplicita e protetta da conferma.
