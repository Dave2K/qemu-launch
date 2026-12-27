# Matrice di parità funzionale Bash → Python

> Stato iniziale: BASELINE DA VERIFICARE.  
> Questa matrice è il registro di accettazione della migrazione. Nessuna voce è PASS solo perché esiste un file Bash corrispondente.

## Stati

- **NOT AUDITED** — comportamento non ancora inventariato completamente.
- **SPECIFIED** — comportamento e criterio di accettazione documentati.
- **IMPLEMENTED** — implementazione Python presente.
- **PASS** — test riproducibile superato con evidenza registrata.
- **FAIL** — test eseguito e comportamento non conforme.
- **BLOCKED** — test non eseguibile per dipendenza esterna, privilegi o hardware; riportare la causa.
- **DEPRECATED** — funzione esclusa con decisione approvata e piano di rimozione.

## Regola di accettazione

Una riga può diventare PASS soltanto quando:
1. è stato descritto il comportamento Bash osservabile;
2. sono noti input, output, errori, exit status ed effetti collaterali;
3. esiste un test appropriato;
4. la versione Python supera il test;
5. cleanup e regressioni correlate sono verificati;
6. l'evidenza (comando, report o log) è collegata alla riga.

## Matrice

| ID | Area | Comportamento da preservare | Test minimo | Stato |
|---|---|---|---|---|
| CORE-001 | CLI bootstrap | Parsing opzioni, gestione di `-c` e passaggio del percorso al loader | Opzione presente/assente e argomenti non validi | NOT AUDITED |
| CORE-002 | Defaults | Fallback e default dinamici per VM | Fixture di default per OS/profilo | NOT AUDITED |
| CORE-003 | Error handling | Errori inattesi, exit code e cleanup | Fault injection per ogni fase | NOT AUDITED |
| CORE-004 | Logging | Livelli, destinazione file/console e output essenziale/verboso | Test livelli e redazione segreti | NOT AUDITED |
| CORE-005 | Lifecycle | Preparazione, avvio, stop, reboot, cleanup | Test end-to-end su host Linux | NOT AUDITED |
| CORE-006 | Concorrenza | Doppio avvio e PID/socket obsoleti | Due avvii concorrenti e PID non QEMU | NOT AUDITED |
| QEMU-001 | Command line | Ordine e contenuto degli argomenti QEMU | Snapshot per configurazioni di riferimento | NOT AUDITED |
| QEMU-002 | Processo | Foreground/daemon, log, PID e codici uscita | Processo fake e QEMU reale | NOT AUDITED |
| QEMU-003 | Monitor | Connessione monitor e comandi di gestione | Test HMP/QMP con socket fake e reale | NOT AUDITED |
| QEMU-004 | Informazioni VM | Parametri, uptime, CPU, memoria, storage, rete, A/V | Fixture output e query QMP | NOT AUDITED |
| CFG-001 | Config schema | Parsing e validazione di tutti i parametri esistenti | Tabella chiavi/default/tipi | NOT AUDITED |
| CFG-002 | Config loading | Risoluzione file, precedenza tra fonti e percorsi | Precedenza, percorsi relativi/assoluti e file mancante | NOT AUDITED |
| CFG-003 | Config model | Struttura dei profili e associazione dei parametri ai dispositivi | Fixture per profili e relazioni device | NOT AUDITED |
| CFG-004 | Config legacy | Importazione di `windows.conf` e gestione delle espansioni Bash senza eseguire il file | Conversione e confronto valori | NOT AUDITED |
| DEV-001 | Modello device | ID, tipo, profilo, parametri e relazioni | Test ID univoci e profili | NOT AUDITED |
| DEV-002 | Drive | Collegamento drive e backend | Snapshot e test QEMU | NOT AUDITED |
| DEV-003 | NVMe | Controller, namespace, seriali e associazioni | Più controller/namespace e ID | NOT AUDITED |
| DEV-004 | SATA | Controller e drive SATA | Configurazioni multiple | NOT AUDITED |
| DEV-005 | SCSI | Controller e drive SCSI | Configurazioni multiple | NOT AUDITED |
| DEV-006 | VirtIO Block | Controller e drive VirtIO Block | Configurazioni multiple | NOT AUDITED |
| DEV-007 | Network | Backend e MAC address | Validità MAC e argomenti QEMU | NOT AUDITED |
| DEV-008 | USB | Controller, permessi, hotplug e rimozione | QMP e dispositivo reale | NOT AUDITED |
| DEV-009 | Audio/video/input | Builder grafica, audio e input | Snapshot per profili supportati | NOT AUDITED |
| SVC-001 | TPM | Setup, socket, stato, argomenti e cleanup swtpm | Avvio/stop e stato persistente | NOT AUDITED |
| SVC-002 | VirtIOFS | virtiofsd, socket, tag, permessi e cleanup | Avvio guest e arresto | NOT AUDITED |
| SVC-003 | HugePages | Calcolo, allocazione, argomenti e rilascio | Test host controllato | NOT AUDITED |
| HOST-001 | Host info | OS, versione, CPU, virtualizzazione e KVM | Fixture e host Linux | NOT AUDITED |
| HOST-002 | Dependencies | Binari, pacchetti e moduli kernel richiesti | Binari presenti/assenti | NOT AUDITED |
| HOST-003 | Privileges | Verifica sudo e privilegi minimi | Utente non privilegiato | NOT AUDITED |
| HOST-004 | Permissions | KVM, USB e file device | Test permessi controllato | NOT AUDITED |
| HOST-005 | VFIO/IOMMU | Rilevamento IOMMU, gruppi e stato VFIO | Fixture + host dedicato | NOT AUDITED |
| HOST-006 | Passthrough scripts | Backup, modifica host e rollback | Revisione sicurezza + test isolato | NOT AUDITED |
| IF-001 | Menu | Menu principale e navigazione | Test interfaccia/CLI | NOT AUDITED |
| IF-002 | USB menu | Selezione e gestione USB da menu | Test manuale e QMP | NOT AUDITED |
| IF-003 | VM info | Riepilogo e diagnostica VM | Output di riferimento | NOT AUDITED |
| IF-004 | Message modes | Essenziale e verboso, senza pause bloccanti non richieste | Test terminale interattivo/non interattivo | NOT AUDITED |
| TEST-007 | Utility scripts | Classificazione e destinazione degli script di test | Inventario con owner e decisione | NOT AUDITED |


## Colonne da aggiungere durante l'esecuzione

Per ogni ID mantenere anche: riferimento al codice Bash, modulo Python, test, commit, data, host/versione QEMU, esito, link al report, note e approvatore.

## Gate finale

La dismissione Bash richiede:
- tutte le righe obbligatorie in PASS;
- le righe non applicabili in DEPRECATED con motivazione approvata;
- nessuna riga NOT AUDITED, FAIL o BLOCKED non risolta nelle funzioni essenziali;
- test lifecycle reali superati;
- piano di rollback e documentazione aggiornata.
