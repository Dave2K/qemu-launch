# Registro delle decisioni architetturali

Questo documento è la fonte ufficiale delle decisioni architetturali (ADR). Le decisioni approvate sono vincolanti nel proprio ambito. Una decisione approvata può essere modificata o sostituita solo tramite una nuova ADR che ne spieghi motivazione, impatto e riferimenti.

## 1. Stati delle ADR

| Stato | Significato |
|---|---|
| PROPOSED | Proposta non approvata; non è vincolante e non autorizza implementazioni definitive |
| ACCEPTED | Decisione approvata e vincolante nel proprio ambito |
| REJECTED | Proposta esaminata e respinta; conservarne motivazione e alternative |
| SUPERSEDED | Decisione sostituita da una ADR successiva; mantenere il riferimento alla sostituzione |

Le questioni ancora da decidere sono indicate separatamente come `OPEN`; non sono ADR approvate. Quando una questione viene affrontata, creare una nuova ADR con il successivo ID disponibile.

## 2. Registro delle decisioni

### ADR-001 — Migrazione progressiva invece di riscrittura big-bang

- **Stato:** PROPOSED
- **Data:** non registrata nel documento originale.
- **Contesto:** la sostituzione del motore Bash coinvolge lifecycle, processi, servizi e cleanup, con rischio di regressioni.
- **Decisione proposta:** migrare per aree verticali mantenendo Bash come baseline temporanea.
- **Motivazione:** ridurre il rischio di regressioni e consentire verifiche progressive.
- **Alternative considerate:** riscrittura completa in un'unica fase.
- **Conseguenze:** per un periodo limitato convivranno implementazione di riferimento e implementazione nuova; evitare duplicazione permanente.

### ADR-002 — Python come linguaggio del progetto

- **Stato:** ACCEPTED
- **Data:** non registrata nel documento originale.
- **Contesto:** necessità di un linguaggio unico per la gestione strutturata di stato, processi, errori, test e interfacce.
- **Decisione:** **Python è il linguaggio di implementazione del motore applicativo qemu-launch**. Tutti i nuovi componenti applicativi — core, configurazione, dispositivi, servizi, integrazione host, orchestrazione QEMU e interfacce CLI/TUI — devono essere sviluppati in Python.
- **Ambito:** Bash non è il linguaggio target e non deve essere usato per introdurre nuove funzionalità applicative. Gli script Bash esistenti restano temporaneamente come implementazione legacy e riferimento per la parità durante la migrazione; potranno essere rimossi quando le rispettive funzioni saranno migrate e verificate.
- **Motivazione:** gestione strutturata di stato, processi, errori, test e interfacce, con un unico linguaggio per il motore e i suoi servizi applicativi.
- **Conseguenze:** ogni nuova implementazione e ogni nuovo test del prodotto devono seguire l'architettura Python. La versione minima di Python, il packaging e la politica delle dipendenze restano decisioni tecniche da definire; non rimettono in discussione la scelta del linguaggio.

### ADR-003 — TOML per le configurazioni VM

- **Stato:** PROPOSED
- **Data:** non registrata nel documento originale.
- **Contesto:** i file Bash caricati con `source` sono codice eseguibile e non costituiscono un formato dichiarativo sicuro.
- **Decisione proposta:** adottare TOML con schema versionato e validazione.
- **Motivazione:** file dichiarativi leggibili e non eseguibili; parser `tomllib` disponibile nella standard library Python 3.11+.
- **Alternative considerate:** YAML, JSON, INI e mantenimento dei file Bash.
- **Conseguenze:** serve un importatore per le configurazioni legacy. `tomllib` non scrive TOML; la libreria di scrittura va scelta solo se necessaria.

### ADR-004 — QMP come interfaccia primaria di controllo runtime

- **Stato:** PROPOSED
- **Data:** non registrata nel documento originale.
- **Contesto:** il controllo runtime deve essere strutturato e distinguere risposte, eventi asincroni ed errori.
- **Decisione proposta:** usare QMP per query e operazioni strutturate quando disponibili; mantenere HMP solo per casi motivati.
- **Motivazione:** protocollo JSON progettato per il controllo macchina da applicazioni.
- **Alternative considerate:** uso prevalente di HMP e parsing dell'output testuale.
- **Conseguenze:** implementare handshake, eventi asincroni, timeout, errori e compatibilità di versione.

### ADR-005 — CLI/TUI prima della GUI

- **Stato:** ACCEPTED
- **Dettagli tecnici:** OPEN
- **Data:** non registrata nel documento originale.
- **Contesto:** la prima interfaccia deve consentire gestione affidabile delle VM senza vincolare il motore a un framework grafico.
- **Decisione:** dare priorità a una gestione testuale delle VM. La GUI è futura e non rientra nella prima migrazione.
- **Motivazione:** mantenere separati i casi d'uso applicativi dalle tecnologie di presentazione.
- **Conseguenze:** i casi d'uso applicativi devono essere indipendenti dall'interfaccia; framework CLI e TUI restano da scegliere.

### ADR-006 — Struttura documentale per responsabilità

- **Stato:** ACCEPTED
- **Data:** non registrata nel documento originale.
- **Contesto:** le specifiche architetturali devono seguire responsabilità e confini funzionali del motore.
- **Decisione:** organizzare `docs/architecture/` secondo le aree core, config, devices, services, host, qemu, interfaces, testing e migration.
- **Motivazione:** rendere le specifiche localizzabili e mantenere la tracciabilità per area.
- **Conseguenze:** ogni area mantiene la propria specifica e aggiorna la documentazione quando cambia il contratto.

## 3. Questioni aperte

Le seguenti questioni non sono decisioni e non autorizzano la scelta implicita di una soluzione:

1. Versione minima Python e modalità di installazione (pacchetto, venv, launcher).
2. Framework CLI e TUI; evitare di scegliere una dipendenza prima di definire i requisiti.
3. Schema definitivo TOML e gestione dei segreti.
4. Gestione privilegi: helper dedicato, PolicyKit o invocazione mirata di sudo.
5. Persistenza del registro VM e layout delle directory dati.
6. Politica per log, rotazione e retention.
7. Compatibilità QEMU minima e matrice delle versioni testate.
8. Se e come mantenere HMP per comandi non coperti da QMP.
9. Destinazione degli script sperimentali e di passthrough.
10. Distribuzione e aggiornamento dell'applicazione.

Quando una questione aperta viene risolta, creare una nuova ADR e aggiornare i documenti impattati. Non trasformare direttamente una voce OPEN in una decisione senza registrare contesto, alternative e conseguenze.

## 4. Modello per nuove ADR

Ogni nuova ADR deve contenere almeno:

- ID permanente e titolo;
- stato;
- data nel formato `YYYY-MM-DD`;
- contesto e problema da risolvere;
- decisione o proposta formulata in modo esplicito;
- motivazione;
- alternative considerate e motivi di esclusione;
- conseguenze, vincoli e impatti sulle aree;
- riferimenti a requisiti, documenti e test interessati.

Gli ID non si riutilizzano. Le ADR approvate non si riscrivono per cambiare una decisione: creare una nuova ADR e marcare la precedente SUPERSEDED, mantenendo entrambi i documenti nel registro.
