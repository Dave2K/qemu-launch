# Mappa dei sorgenti — baseline corrente

> **Baseline del codice:** commit `2eed9966793983613aeb767597947670108cf6cc` sul branch `fix/runtime-lifecycle-safety`.  
> **Ricognizione documentale:** aggiornata durante TRACE-005; i commit successivi della documentazione non cambiano la baseline dei sorgenti.  
> Questa mappa descrive l'albero corrente e non dichiara completato l'audit funzionale di ogni file.

## Gerarchia delle evidenze

Per descrivere il comportamento implementato prevale il codice della baseline. I test forniscono evidenza del comportamento coperto, ma il loro esito deve essere verificato eseguendoli. La documentazione storica è materiale di confronto e non prevale sul codice. La nuova documentazione deve distinguere:
- **statica:** dedotta dalla lettura del sorgente;
- **dinamica:** osservata eseguendo test o programma in un ambiente dichiarato;
- **esterna:** verificata su specifiche e documentazione ufficiale di dipendenze/versioni.

Una descrizione statica non equivale a prova runtime; un test non dimostra comportamenti non coperti.

## Inventario per area

| Percorso | Categoria | Responsabilità osservata / verifiche richieste |
|---|---|---|
| `launch.sh` | entrypoint runtime | Bootstrap, CLI `-c`, caricamento configurazione e moduli, lifecycle VM, gestione istanza esistente, avvio e cleanup. |
| `tools.sh`, `tools_utils.sh` | interfaccia runtime secondaria | Menu interattivo, ispezione QEMU, USB hotplug, shutdown guest e terminazione QEMU. Verificare comandi HMP/QMP e privilegi. |
| `config/defaults.json`, `config/load_defaults.py` | default e loader | Validazione JSON e generazione di assegnazioni Bash consumate dal launcher con `eval`; documentare formato e confine di fiducia. |
| `modules/fallback_config.sh` | configurazione runtime | Default, costanti, profili e parametri device; viene caricato come Bash. |
| `modules/error_handling.sh`, `modules/logging.sh` | infrastruttura runtime | Trap, cleanup in uscita, propagazione errori e logging. |
| `modules/process_manager.sh` | lifecycle processi | Identità QEMU via `/proc`, PID file, ricerca processi, QMP powerdown/status/quit. |
| `modules/vm_config.sh`, `modules/vm_device.sh` | modello/configurazione dispositivi | Parsing richieste, registri associativi, allocazione device/controller e caricamento dinamico dei builder. |
| `modules/qemu_arguments.sh` | composizione QEMU | Argomenti generali e orchestrazione dei builder specializzati. |
| `modules/device/*.sh` | builder dispositivi | Drive, rete, NVMe, SATA, SCSI, USB e VirtIO Block; controller, bus, namespace, ID e parametri. |
| `modules/graphic.sh`, `audio.sh`, `input.sh`, `cpu-pinning.sh` | builder hardware virtuale | Grafica, audio, input e affinità vCPU. Nota: `input.sh` è presente ma il suo `source` è commentato in `launch.sh`. |
| `modules/hugepages.sh` | risorse host | Prenotazione/rilascio HugePages, lock globale e argomenti memory backend. |
| `modules/swtpm.sh` | servizio ausiliario | Avvio e cleanup swtpm, stato TPM, socket e PID file. |
| `modules/virtiofs.sh` | servizio ausiliario | Avvio/cleanup virtiofsd, directory condivisa, socket e argomenti vhost-user-fs. |
| `modules/host_info.sh`, `sw_support.sh`, `misc.sh`, `utils.sh` | rilevamento e supporto host | Rilevamento CPU/IOMMU/OS, dipendenze, moduli kernel, permessi, ambiente e utility. Registrare separatamente i side effect. |
| `ubuntu.conf`, `windows.conf` | configurazioni VM | File Bash eseguiti tramite `source`; input eseguibile fidato, non dati passivi. |
| `tests/*` | test automatizzati | Suite Bash, test con mock per cleanup, default, ambiente, error handling, process manager e QMP. I test presenti non sono stati eseguiti nella ricognizione remota. |
| `script-test/*` | diagnostica, esperimenti e prototipi | Script Bash/Python eterogenei; classificare singolarmente. Non considerarli automaticamente test di regressione. |
| `script_passtrough/*` | procedure host ad alto impatto | Verifica NVIDIA e procedure VFIO che modificano GRUB, modprobe, moduli kernel e initramfs. Solo analisi read-only durante l'audit. |
| `.vscode/launch.json`, `qemu-launch.code-workspace` | ambiente sviluppo | Configurazione editor/workspace; verificare target e percorsi effettivi. |
| `README.md`, `AUTOSIZE_TRACKING.md`, `docs/*` | documentazione | Confrontare ogni affermazione con la baseline sorgente; le matrici Python sono blueprint se non esiste implementazione corrispondente. |
| `.gitignore` | repository | Artefatti ignorati, output e file runtime. |
| `tools.sh`, `tools_utils.sh`, `tools_utils.sh`, `tools.sh` | entrypoint/tool root | I file sono strumenti versionati, non moduli caricati dal launcher principale. |

## Differenze rispetto alla mappa storica

La mappa storica `source-map.md` resta riferita alla baseline `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c` e non deve essere aggiornata retroattivamente per farla sembrare una ricognizione del branch corrente.

Nel branch corrente sono presenti almeno:
- `modules/process_manager.sh`;
- `tests/` con suite e test Bash;
- `config/defaults.json` e `config/load_defaults.py`;
- configurazione `ubuntu.conf` oltre a `windows.conf`;
- `AUTOSIZE_TRACKING.md`.

L'albero corrente non contiene `src/qemu_launch/` né `pyproject.toml`: le specifiche architetturali Python sono un target progettuale, non prova di un package Python già implementato.

## Limiti e attività residue

- Inventario dei file completato a livello di tree Git per la baseline indicata; contenuto e ruolo non sono ancora verificati in dettaglio per ogni file.
- Le funzioni, i globali, le dipendenze e gli effetti collaterali richiedono inventari puntuali.
- Le suite in `tests/` devono essere eseguite in ambiente Linux controllato prima di assegnare esiti PASS.
- Le versioni QEMU e virtiofsd supportate devono essere definite e verificate prima di certificare le guide tecniche.
- Gli script passthrough non devono essere eseguiti durante questa attività.
