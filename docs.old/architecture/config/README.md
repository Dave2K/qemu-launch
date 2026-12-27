# Configurazione e profili VM

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.\n> Nota: TOML è un formato candidato, non ancora congelato. Il helper esistente `config/load_defaults.py` valida i default JSON e produce assegnazioni Bash; non costituisce da solo l'implementazione target del sottosistema di configurazione.

## Obiettivi

Sostituire gradualmente i file Bash caricati con `source` con configurazioni dichiarative, versionate e validate. La configurazione non deve poter eseguire codice o comandi sul sistema host.

## Formato candidato

TOML è il candidato iniziale per i file delle VM, perché è leggibile, supporta tipi e sezioni e dispone di parser nella libreria standard Python (`tomllib`, Python 3.11+). La scrittura/aggiornamento dei file richiederà una decisione separata: `tomllib` legge TOML ma non lo serializza.

Esempio puramente illustrativo:

```toml
schema_version = 1

[vm]
name = "VM-Windows"
os_type = "WINDOWS"

[resources]
memory = "8G"
vcpus = 4

[machine]
type = "q35"
accel = "kvm"

[tpm]
enabled = true

[virtiofs]
enabled = true
host_path = "/home/user/Workspace"
guest_tag = "Workspace"
```

Non copiare questo esempio come configurazione definitiva: i campi, i default e le unità devono essere ricavati dall'intero insieme delle opzioni esistenti.

## Requisiti

- Schema versionato e validazione rigorosa di chiavi, tipi, valori e campi obbligatori.
- Default espliciti e documentati; distinguere valore assente, `false`, `auto` e stringa vuota.
- Percorsi relativi risolti rispetto alla posizione del file di configurazione o a una regola dichiarata, mai in base casuale alla working directory.
- Espansione variabili limitata, deterministica e non equivalente a `eval` o `source`.
- Segreti e materiale TPM non memorizzati in chiaro nella configurazione.
- Errori di validazione riportano file, chiave e valore problematico senza stampare segreti.
- Compatibilità temporanea con `windows.conf` tramite un importatore controllato, non tramite esecuzione del file Bash.
- Migrazione dei profili e delle configurazioni con report delle chiavi convertite, non supportate o ambigue.

## Modello interno

La lettura TOML deve produrre oggetti tipizzati e validati. Il resto dell'applicazione non deve interrogare dizionari TOML arbitrari o conoscere i nomi delle chiavi testuali.

## Inventario da completare

Estrarre tutte le variabili da `modules/fallback_config.sh`, `windows.conf`, `modules/vm_config.sh`, `modules/vm_device.sh` e dai moduli che leggono configurazioni. Per ciascuna registrare tipo, default, obbligatorietà, unità, dipendenze, validazione e destinazione nel nuovo schema.
