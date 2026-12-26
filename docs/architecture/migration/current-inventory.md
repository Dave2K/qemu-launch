# Inventario della repository alla baseline

> **Baseline sorgente:** commit `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` sul branch `docs/python-migration-blueprint`.  
> **Ambito:** fotografia iniziale della struttura sorgente a quel commit; non sostituisce un audit riga-per-riga di ogni funzione e parametro.

## Albero funzionale osservato

| Area attuale | File / directory principali | Destinazione proposta |
|---|---|---|
| Entry point e lifecycle | `launch.sh` | `core/`, `qemu/` |
| Logging/errori | `modules/logging.sh`, `modules/error_handling.sh` | `core/` |
| Default e fallback | `modules/fallback_config.sh` | `config/` |
| Configurazione VM | `modules/vm_config.sh` | `config/` |
| Modello dispositivi | `modules/vm_device.sh` | `devices/` |
| Builder QEMU | `modules/qemu_arguments.sh` | `qemu/`, `devices/` |
| Storage | `modules/device/drive.sh`, `nvme.sh`, `sata.sh`, `scsi.sh`, `virtioblk.sh` | `devices/storage/` |
| Rete e USB | `modules/device/network.sh`, `usb.sh` | `devices/network/`, `devices/usb/` |
| Audio/video/input | `modules/audio.sh`, `graphic.sh`, `input.sh` | `devices/` |
| TPM | `modules/swtpm.sh` | `services/tpm/` |
| Filesystem condiviso | `modules/virtiofs.sh` | `services/virtiofs/` |
| HugePages | `modules/hugepages.sh` | `services/hugepages/` |
| Host e dipendenze | `modules/host_info.sh`, `sw_support.sh`, `misc.sh`, `utils.sh` | `host/`, `core/` |
| CPU pinning | `modules/cpu-pinning.sh` | `host/cpu/` |
| Menu e gestione VM | `tools.sh`, `tools_utils.sh` | `interfaces/`, `qemu/`, `core/` |
| Configurazione esempio | `windows.conf` | `configs/` (TOML) |
| Diagnostica e prove | `script-test/` | `tests/` o `tools/` dopo classificazione |
| Passthrough host | `script_passtrough/` | `host/passthrough/` (dopo audit sicurezza) |
| Documentazione QEMU | `docs/*.md` | mantenere e collegare alla documentazione per area |

## Differenze successive alla baseline

Il branch di manutenzione `fix/runtime-lifecycle-safety` contiene `modules/process_manager.sh`, assente nel commit sorgente indicato sopra. Il modulo non appartiene a questa fotografia iniziale e non va retrodatato nell'inventario della baseline. Un audit esteso al branch di manutenzione dovrà registrarlo separatamente, usando una baseline aggiornata.

## Script Python già presenti

- `script-test/parse_config.py`
- `script-test/print_vm_config.py`
- `script-test/print_vm_config_first.py`

Sono strumenti ausiliari/di analisi, non costituiscono ancora un'architettura Python del prodotto. Valutare se riutilizzarli, riscriverli come strumenti di migrazione o eliminarli dopo averne documentato lo scopo.

## Osservazioni da approfondire

- `launch.sh` carica `windows.conf` come codice Bash e usa fallback globali.
- La configurazione e i dispositivi sono rappresentati tramite array associativi e funzioni di accesso.
- I builder compongono liste di argomenti QEMU; preservare ordine e duplicati intenzionali.
- Il lifecycle avvia servizi ausiliari prima di QEMU e usa watcher/cleanup in modalità daemon.
- `tools.sh` e `tools_utils.sh` combinano interfaccia, processi, monitor e diagnostica: la separazione va fatta per responsabilità, non per semplice traduzione file-per-file.
- Gli script di passthrough modificano configurazioni host e richiedono una revisione di sicurezza prima di essere inclusi nel percorso ordinario.
- I documenti esistenti `bus_object.md`, `drive.md`, `nvme.md` e `comandi_vari.md` devono essere conservati e collegati alle nuove specifiche.

## Attività per chiudere la baseline

1. Elencare tutte le funzioni Bash e le variabili globali lette/scritte.
2. Tracciare le dipendenze tra funzioni e moduli.
3. Estrarre ogni opzione di configurazione, default e validazione.
4. Registrare tutti i comandi esterni e i privilegi richiesti.
5. Rilevare gli effetti collaterali su file, socket, processi e host.
6. Associare ogni comportamento a uno o più test riproducibili.
