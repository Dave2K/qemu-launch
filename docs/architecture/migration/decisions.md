# Registro delle decisioni architetturali

> Le voci marcate PROPOSED non sono decisioni definitive. Le decisioni ACCEPTED sono vincolanti per le fasi successive; modificarle richiede una nuova decisione motivata.

## ADR-001 — Migrazione progressiva invece di riscrittura big-bang

- Stato: PROPOSED
- Decisione proposta: migrare per aree verticali mantenendo Bash come baseline temporanea.
- Motivazione: ridurre il rischio di regressioni in lifecycle, processi e cleanup.
- Conseguenza: per un periodo limitato convivranno implementazione di riferimento e implementazione nuova; evitare duplicazione permanente.

## ADR-002 — Python come linguaggio del progetto

- Stato: ACCEPTED
- Decisione: **Python è il linguaggio di implementazione del motore applicativo qemu-launch**. Tutti i nuovi componenti applicativi — core, configurazione, dispositivi, servizi, integrazione host, orchestrazione QEMU e interfacce CLI/TUI — devono essere sviluppati in Python.
- Ambito: Bash non è il linguaggio target e non deve essere usato per introdurre nuove funzionalità applicative. Gli script Bash esistenti restano temporaneamente come implementazione legacy e riferimento per la parità durante la migrazione; potranno essere rimossi quando le rispettive funzioni saranno migrate e verificate.
- Motivazione: gestione strutturata di stato, processi, errori, test e interfacce, con un unico linguaggio per il motore e i suoi servizi applicativi.
- Conseguenze: ogni nuova implementazione e ogni nuovo test del prodotto devono seguire l'architettura Python. La versione minima di Python, il packaging e la politica delle dipendenze restano decisioni tecniche da definire; non rimettono in discussione la scelta del linguaggio.

## ADR-003 — TOML per le configurazioni VM

- Stato: PROPOSED
- Decisione proposta: adottare TOML con schema versionato e validazione.
- Motivazione: file dichiarativi leggibili e non eseguibili; parser `tomllib` disponibile nella standard library da Python 3.11.
- Alternative: YAML, JSON, INI, mantenimento di file Bash.
- Conseguenza: serve un importatore per le configurazioni legacy. `tomllib` non scrive TOML; la libreria di scrittura va scelta solo se necessaria.

## ADR-004 — QMP come interfaccia primaria di controllo runtime

- Stato: PROPOSED
- Decisione proposta: usare QMP per query e operazioni strutturate quando disponibili; mantenere HMP solo per casi motivati.
- Motivazione: protocollo JSON progettato per controllo macchina da applicazioni.
- Conseguenza: implementare handshake, eventi asincroni, timeout, errori e compatibilità di versione.

## ADR-005 — CLI/TUI prima della GUI

- Stato: DIRECTION ACCEPTED, dettagli tecnici OPEN
- Decisione: dare priorità a una gestione testuale delle VM. La GUI è futura e non rientra nella prima migrazione.
- Conseguenza: i casi d'uso applicativi devono essere indipendenti dall'interfaccia.

## ADR-006 — Struttura documentale per responsabilità

- Stato: ACCEPTED
- Decisione: organizzare `docs/architecture/` secondo le aree core, config, devices, services, host, qemu, interfaces, testing e migration.
- Conseguenza: ogni area mantiene la propria specifica e aggiorna la documentazione quando cambia il contratto.

## Decisioni aperte

1. Versione minima Python e modalità di installazione (pacchetto, venv, launcher);
2. Framework CLI e TUI; evitare di scegliere una dipendenza prima di definire i requisiti.
3. Schema definitivo TOML e gestione dei segreti.
4. Gestione privilegi: helper dedicato, policykit o invocazione mirata di sudo.
5. Persistenza del registro VM e layout delle directory dati.
6. Politica per log, rotazione e retention.
7. Compatibilità QEMU minima e matrice versioni testate.
8. Se e come mantenere HMP per comandi non coperti da QMP.
9. Destinazione degli script sperimentali e di passthrough.
10. Distribuzione e aggiornamento dell'applicazione.

## Modello per nuove decisioni

Ogni nuova ADR deve contenere: ID, titolo, stato, contesto, decisione, alternative considerate, conseguenze, data e riferimenti ai test/documenti interessati.
