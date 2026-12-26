# Architettura target di qemu-launch

> **Linguaggio target:** Python, decisione approvata (ADR-002).  
> **Stato dell'architettura:** blueprint iniziale; specifiche di dettaglio e implementazione ancora in progettazione/migrazione.  
> **Ambito:** migrazione progressiva del motore Bash legacy verso Python, preservando il comportamento verificato dell'applicazione.

## 1. Obiettivo

Definire la struttura del motore Python, i confini tra componenti, i contratti e i criteri di accettazione. La scelta di Python come linguaggio del progetto è approvata: ogni nuovo componente applicativo deve essere scritto in Python. Il motore Bash esistente resta temporaneamente in funzione come baseline; non va rimosso finché la parità funzionale delle relative responsabilità non è dimostrata.

## 2. Principi architetturali

1. **Parità prima della sostituzione:** ogni comportamento esistente deve essere inventariato, classificato e verificato.
2. **Separazione delle responsabilità:** configurazione, modello VM, dispositivi, servizi host, processo QEMU e interfaccia non devono dipendere circolarmente.
3. **QEMU resta il motore di virtualizzazione:** Python orchestra processi e protocolli, non reimplementa QEMU.
4. **Linux resta la fonte delle primitive host:** KVM, VFIO, IOMMU, permessi, HugePages e dispositivi sono gestiti tramite API e strumenti di sistema.
5. **Interfacce sostituibili:** CLI iniziale, TUI successiva e possibile GUI devono usare gli stessi servizi applicativi.
6. **Configurazioni dichiarative:** i file VM non devono essere codice eseguibile.
7. **Sicurezza e cleanup:** ogni risorsa acquisita deve avere un proprietario e una procedura di rilascio, inclusi errori e interruzioni.
8. **Testabilità:** le operazioni esterne devono essere incapsulate dietro interfacce sostituibili nei test.

## 3. Organizzazione della documentazione

Ogni area architetturale mantiene due documenti:

- `README.md`: specifica dell'area, responsabilità, contratti, vincoli e criteri di accettazione.
- `traceability.md`: collegamenti puntuali tra comportamento sorgente, requisito, componente target, test ed evidenza.

| Area | Specifica architetturale | Tracciabilità |
|---|---|---|
| Core | [core/README.md](core/README.md) | [core/traceability.md](core/traceability.md) |
| Configurazione | [config/README.md](config/README.md) | [config/traceability.md](config/traceability.md) |
| Dispositivi | [devices/README.md](devices/README.md) | [devices/traceability.md](devices/traceability.md) |
| Servizi | [services/README.md](services/README.md) | [services/traceability.md](services/traceability.md) |
| Host | [host/README.md](host/README.md) | [host/traceability.md](host/traceability.md) |
| QEMU | [qemu/README.md](qemu/README.md) | [qemu/traceability.md](qemu/traceability.md) |
| Interfacce | [interfaces/README.md](interfaces/README.md) | [interfaces/traceability.md](interfaces/traceability.md) |
| Test | [testing/README.md](testing/README.md) | [testing/traceability.md](testing/traceability.md) |
| Migrazione | [migration/README.md](migration/README.md) | [migration/traceability.md](migration/traceability.md) |

La [tracciabilità generale](traceability.md) aggrega le aree e definisce gli ID, gli stati e i gate comuni.

## 4. Standard per le specifiche di area

Ogni `README.md` di area deve essere comprensibile autonomamente e contenere, quando applicabili, le sezioni seguenti:

1. **Stato e maturità:** distinguere decisioni approvate, proposte e aspetti aperti; indicare se il codice è assente, parziale, implementato o verificato.
2. **Scopo e responsabilità:** cosa possiede l'area e cosa è esplicitamente fuori dal suo ambito.
3. **Comportamenti e requisiti:** capacità attese, vincoli e invarianti da preservare.
4. **Modello e contratti:** dati, API, input/output, errori e condizioni di validità.
5. **Dipendenze e interazioni:** componenti chiamati, chiamanti e direzione consentita delle dipendenze.
6. **Lifecycle e cleanup:** risorse gestite, transizioni, timeout e comportamento in caso di errore, se pertinenti.
7. **Sicurezza:** privilegi, dati sensibili, input non fidati e operazioni distruttive, se pertinenti.
8. **Criteri di accettazione:** verifiche osservabili e test necessari.
9. **Inventario e tracciabilità:** riferimenti ai sorgenti legacy e alla matrice dell'area.
10. **Decisioni aperte:** questioni non approvate da non trasformare in implementazioni implicite.

Le sezioni non applicabili possono essere omesse; non vanno riempite con testo generico. Gli esempi devono essere marcati come illustrativi finché non diventano contratti approvati.

## 5. Stati della documentazione architetturale

Non usare un unico campo ambiguo `Stato` per descrivere maturità diverse. Quando utile, indicare separatamente:

**Stato della decisione/specificatione**
- `PROPOSED`: proposta da valutare, non vincolante.
- `ACCEPTED`: decisione approvata e vincolante nel proprio ambito.
- `OPEN`: questione ancora da decidere.
- `DEPRECATED`: decisione o specifica superata, con riferimento alla sostituzione.

**Stato di implementazione**
- `NOT_IMPLEMENTED`: implementazione assente.
- `PARTIAL`: implementazione incompleta.
- `IMPLEMENTED`: codice presente, non ancora sufficiente a dimostrare la correttezza.
- `VERIFIED`: criteri di accettazione superati con evidenze registrate.

Una decisione `ACCEPTED` non implica che la funzionalità sia implementata. `IMPLEMENTED` non equivale a `VERIFIED`. Gli stati di tracciabilità dei requisiti sono definiti separatamente in [traceability.md](traceability.md).

## 6. Standard delle decisioni architetturali

Le decisioni vincolanti e le proposte sono registrate in [migration/decisions.md](migration/decisions.md). Ogni nuova ADR deve avere:

- ID permanente e titolo;
- stato;
- data;
- contesto e problema da risolvere;
- decisione o proposta formulata in modo esplicito;
- alternative considerate e motivi di esclusione;
- conseguenze, vincoli e impatti sulle aree;
- riferimenti a requisiti, documenti e test interessati.

Le ADR approvate non si riscrivono per rappresentare una decisione diversa: una modifica sostanziale richiede una nuova ADR che sostituisce la precedente e ne conserva il riferimento storico.

## 7. Audit della repository sorgente

La progettazione Python deve essere basata sull'audit dei sorgenti Bash correnti. Il piano operativo, gli inventari e le schede di analisi sono in [audit/README.md](../audit/README.md). L'audit descrive il comportamento esistente; questa sezione descrive il target. Non confondere i due livelli.

## 8. Struttura software proposta

La struttura è indicativa e va confermata durante la progettazione dei contratti:

```text
src/qemu_launch/
  core/
  config/
  devices/
  services/
  host/
  qemu/
  interfaces/
  __main__.py
tests/
  unit/
  integration/
  system/
```

Le directory documentali rispecchiano le aree funzionali, ma non impongono che ogni documento corrisponda a un singolo modulo Python.

## 9. Regole di dipendenza

- `interfaces` può invocare i servizi applicativi, ma non deve costruire direttamente comandi QEMU.
- `core` coordina il lifecycle e dipende da contratti, non da dettagli dell'interfaccia.
- `config` produce oggetti validati e non avvia processi.
- `devices` produce descrizioni tipizzate dei dispositivi; il livello QEMU le traduce in argomenti.
- `services` gestisce risorse esterne con operazioni esplicite di prepare/start/stop/cleanup.
- `host` rileva capacità e applica operazioni host autorizzate.
- `qemu` possiede il processo QEMU, il command line builder e il client QMP.
- Nessun modulo deve eseguire `sudo` indiscriminatamente o interpolare input non validato in una shell.

## 10. Decisioni ancora aperte

Le decisioni non approvate sono raccolte in [migration/decisions.md](migration/decisions.md). Non introdurre dipendenze runtime, formati definitivi o API pubbliche finché non sono state motivate e approvate.

## 11. Stato complessivo

La scelta del linguaggio è definitiva; il blueprint e la suddivisione in aree sono definiti a livello iniziale. I contratti e le specifiche di dettaglio devono essere completati e verificati contro il codice e i comportamenti correnti. La documentazione non è una specifica completa di ogni opzione QEMU e non dimostra, da sola, la parità funzionale.
