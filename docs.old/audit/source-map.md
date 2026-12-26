# Mappa iniziale dei sorgenti

> Ricognizione dell'albero Git alla baseline `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`.  
> Questa mappa classifica i percorsi; non dichiara completato l'audit del contenuto.

| Percorso attuale | Categoria audit | Cosa verificare |
|---|---|---|
| `launch.sh` | entrypoint | parsing CLI, bootstrap, sequenza, lifecycle, trap, watcher |
| `modules/*.sh` | modules | funzioni, globali, dipendenze, side effect |
| `modules/device/*.sh` | modules/device | controller, device, bus, ID e argomenti |
| `tools.sh`, `tools_utils.sh` | tools | menu, QEMU monitor, USB, shutdown, diagnostica |
| `windows.conf` | config | chiavi, default, espansioni e compatibilità |
| `script-test/*` | script-test | diagnostica, esperimenti, utility Python, script operativi |
| `script_passtrough/*` | script_passtrough | modifiche host, privilegi, backup e rollback |
| `.vscode/*`, workspace | vscode | task, launch config, terminal behavior e dipendenze editor |
| `docs/*` | repository/docs | documentazione tecnica esistente e fonti QEMU |
| `.gitignore` | repository | artefatti, log, file runtime e output di test |
| file root restanti | repository | installazione, distribuzione e convenzioni |

## Moduli Bash rilevati

- `audio.sh`
- `cpu-pinning.sh`
- `error_handling.sh`
- `fallback_config.sh`
- `graphic.sh`
- `host_info.sh`
- `hugepages.sh`
- `input.sh`
- `logging.sh`
- `misc.sh`
- `qemu_arguments.sh`
- `sw_support.sh`
- `swtpm.sh`
- `utils.sh`
- `virtiofs.sh`
- `vm_config.sh`
- `vm_device.sh`
- sottocartella `device/`: drive, network, nvme, sata, scsi, usb, virtioblk.

## Osservazioni sulla struttura

- La cartella si chiama attualmente `script_passtrough`: mantenere il nome sorgente nell'audit; eventuale rinomina è una decisione separata.
- Nell'albero rilevato non compare una cartella root `tests/`. Non presumere che esista una suite di test organizzata: censire i test presenti in `script-test/` e gli eventuali workflow.
- `.vscode/` contiene `launch.json`; non è stato trovato `.vscode/tasks.json` nella baseline esaminata.
- Sono presenti tre script Python in `script-test/`; valutarli individualmente, senza considerarli automaticamente parte del futuro package.
- La configurazione `windows.conf` viene caricata come shell dal launcher: deve essere studiata come codice eseguibile, non come semplice file dati.

## Da completare

- [ ] Elenco completo dei file e dimensioni.
- [ ] Classificazione di ogni file: runtime, supporto, test, esperimento, documentazione o legacy.
- [ ] Relazioni tra file e ordine di caricamento.
- [ ] File generati a runtime e file versionati.
- [ ] Entry point secondari e invocazioni indirette.
