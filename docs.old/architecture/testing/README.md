# Strategia di test

> Stato della strategia: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Obiettivo

Dimostrare la parità funzionale tra il comportamento Bash corrente e la nuova implementazione Python, non soltanto verificare che il nuovo codice venga eseguito.

## Livelli

### Unit
- validazione configurazioni e default;
- modello VM e transizioni di stato;
- generazione ID e relazioni device/controller;
- builder degli argomenti QEMU;
- calcoli memoria/CPU e logica pura;
- classificazione degli errori.

### Contract
- schema TOML e compatibilità;
- contratti dei servizi;
- interfaccia del process manager;
- client QMP con risposte, eventi ed errori;
- formati di log e codici di uscita.

### Integration
- processi finti per QEMU, swtpm e virtiofsd;
- filesystem temporanei per PID, socket, log e stato TPM;
- avvio/cleanup in presenza di fallimenti in ogni fase;
- menu USB e comandi di gestione runtime tramite QMP.

### System / manual
- avvio reale KVM;
- shutdown da guest e da host;
- reboot;
- chiusura del viewer;
- TPM, VirtIOFS, HugePages;
- storage NVMe/SATA/SCSI/VirtIO;
- USB hotplug;
- passthrough VFIO, se previsto e su host dedicato.

## Test di parità

Per ogni voce della matrice:
1. definire il comportamento Bash osservabile;
2. raccogliere un fixture o un risultato di riferimento;
3. implementare il comportamento Python;
4. confrontare output, effetti collaterali, exit status e cleanup;
5. registrare PASS, FAIL, BLOCKED o NOT TESTED con evidenze.

Non usare snapshot test per congelare bug noti senza prima classificarli. Una correzione di comportamento deve essere registrata come decisione separata e non confusa con la migrazione.

## Strumenti

`pytest` è il candidato per unit e integration test. La scelta delle dipendenze e della configurazione del progetto verrà definita nel relativo `pyproject.toml` quando inizierà l'implementazione.

## Requisiti CI

- test unitari senza privilegi e senza QEMU reale;
- lint e type checking da selezionare;
- test di integrazione separati e identificati;
- nessuna modifica host privilegiata in CI condivisa;
- report essenziale e verboso;
- regressione obbligatoria prima di ogni fase di dismissione Bash.
