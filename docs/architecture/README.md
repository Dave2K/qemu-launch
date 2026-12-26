# Architettura target di qemu-launch

> Stato: proposta architetturale, non implementata.  
> Ambito: migrazione progressiva da Bash a Python mantenendo il comportamento verificato dell'applicazione.

## Obiettivo

Definire prima dell'implementazione la struttura del futuro motore Python, i confini tra componenti, i contratti e i criteri di accettazione. Questa documentazione è la specifica di riferimento della migrazione; non autorizza a rimuovere o riscrivere il motore Bash finché la parità funzionale non è dimostrata.

## Principi

1. **Parità prima della sostituzione:** ogni comportamento esistente deve essere inventariato, classificato e verificato.
2. **Separazione delle responsabilità:** configurazione, modello VM, dispositivi, servizi host, processo QEMU e interfaccia non devono dipendere circolarmente.
3. **QEMU resta il motore di virtualizzazione:** Python orchestra processi e protocolli, non reimplementa QEMU.
4. **Linux resta la fonte delle primitive host:** KVM, VFIO, IOMMU, permessi, HugePages e dispositivi sono gestiti tramite API e strumenti di sistema.
5. **Interfacce sostituibili:** CLI iniziale, TUI successiva e possibile GUI devono usare gli stessi servizi applicativi.
6. **Configurazioni dichiarative:** i file VM non devono essere codice eseguibile.
7. **Sicurezza e cleanup:** ogni risorsa acquisita deve avere un proprietario e una procedura di rilascio, inclusi errori e interruzioni.
8. **Testabilità:** le operazioni esterne devono essere incapsulate dietro interfacce sostituibili nei test.

## Documentazione per area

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

## Audit della repository sorgente

La progettazione Python deve essere basata sull'audit dei sorgenti Bash correnti. Il piano operativo, gli inventari e le schede di analisi sono in [audit/README.md](../audit/README.md).

## Struttura software proposta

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

## Regole di dipendenza

- `interfaces` può invocare i servizi applicativi, ma non deve costruire direttamente comandi QEMU.
- `core` coordina il lifecycle e dipende da contratti, non da dettagli dell'interfaccia.
- `config` produce oggetti validati e non avvia processi.
- `devices` produce descrizioni tipizzate dei dispositivi; il livello QEMU le traduce in argomenti.
- `services` gestisce risorse esterne con operazioni esplicite di prepare/start/stop/cleanup.
- `host` rileva capacità e applica operazioni host autorizzate.
- `qemu` possiede il processo QEMU, il command line builder e il client QMP.
- Nessun modulo deve eseguire `sudo` indiscriminatamente o interpolare input non validato in una shell.

## Decisioni ancora aperte

Le decisioni non approvate sono raccolte in [migration/decisions.md](migration/decisions.md). Non introdurre dipendenze runtime, formati definitivi o API pubbliche finché non sono state motivate e approvate.

## Stato

Questa documentazione definisce il blueprint iniziale. Non è ancora una specifica completa di ogni opzione QEMU: i dettagli devono essere estratti e verificati contro i file e i comportamenti correnti prima di implementare la relativa area.
