# Review preliminare dei comandi esterni

## Provenienza e limiti

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`.
- Inventario: `inventories/external-commands.csv`, 406 call site statici su 49 file Bash/Python.
- Nessun comando è stato eseguito dall'audit.
- I gruppi di stato classificano il contesto del call site/file, non certificano la natura del singolo comando né il suo successo.

## Distribuzione

| Stato | Call site | Significato |
|---|---:|---|
| `STATIC_REVIEW_REQUIRED` | 233 | Call site nel launcher/moduli/runtime non ancora verificati semanticamente uno per uno. |
| `STATIC_REVIEW_REQUIRED_HOST_MUTATING` | 66 | Call site in script/percorsi host-mutating; non significa che ogni comando della categoria modifichi l'host. |
| `STATIC_REVIEW_REQUIRED_STANDALONE` | 52 | Call site in utility e script standalone non caricati automaticamente dal launcher. |
| `STATIC_TEST_HARNESS` | 55 | Call site nei test e nel runner; i test sono NOT_RUN. |

## Esecutabili più frequenti

| Eseguibile | Call site | Contesti principali |
|---|---:|---|
| `grep` | 32 | rilevamento, validazione, parsing e test |
| `chmod` | 31 | permessi device, socket, directory e fixture |
| `rm` | 29 | cleanup runtime, temporanei e test |
| `sleep` | 26 | polling/timeout di processi, socket e test |
| `cat` | 25 | lettura file di stato, procfs e fixture |
| `chown` | 19 | permessi host, socket e directory |
| `mkdir` | 15 | directory runtime, storage e test |
| `stat` | 15 | identità e permessi file/socket |
| `awk` | 15 | parsing e diagnostica |
| `dirname` | 14 | risoluzione path |

I nomi `QEMU_BIN_PATHFILE` e `VIRTIOFSD_BIN_PATHFILE` presenti nella colonna executable sono riferimenti a variabili che contengono il path dell'eseguibile, non nomi di programmi letterali. Il binario QEMU e virtiofsd sono quindi selezionati a runtime dalla configurazione.

## Dipendenze e rischi da verificare

### Runtime principale

I call site coprono:
- strumenti base shell/Linux: `grep`, `cat`, `sed`, `awk`, `stat`, `readlink`, `dirname`, `date`, `tr`, `cut`, `head`, `tail`, `find`, `wc`;
- processi e privilegi: `sudo`, `ps`, `pgrep`, `kill`, `sleep`, `flock`, `mktemp`;
- host e dispositivi: `dmesg`, `lsmod`, `modprobe`, `lspci`, `lsusb`, `udevadm`, `tee`, `chown`, `chmod`;
- runtime VM: QEMU configurato, `virtiofsd`, `swtpm`, `socat`, `remote-viewer`;
- helper Python: `python3`.

### Script standalone e host-mutating

Gli script passthrough possono invocare `sed`, `cp`, `update-grub`, `update-initramfs`, `modprobe`, `tee` e comandi di diagnostica. Non sono caricati dal launcher e non sono stati eseguiti. La presenza di un comando nell'inventario non costituisce autorizzazione a eseguirlo.

### Pacchetti

I nomi dei pacchetti non sono ancora associati in modo affidabile a ogni eseguibile. La mappatura varia per distribuzione e versione; non dedurre dipendenze installabili dal solo nome del comando. Da completare:
- requisito per ogni comando runtime non base;
- controllo effettivo usato dal launcher (`command -v`, path configurato, test di eseguibilità);
- comportamento quando manca il comando;
- privilegi e timeout effettivi;
- differenza tra binario obbligatorio e integrazione opzionale.

## Prossimi controlli

1. Separare comandi built-in Bash, utility POSIX/coreutils e pacchetti opzionali.
2. Ricondurre ogni dipendenza ai controlli di `verify_dependencies()` e ai rami che la usano.
3. Verificare exit status, pipeline, timeout e fallback per i comandi runtime.
4. Associare gli eseguibili dinamici ai valori di configurazione effettivi.
5. Mantenere i test NOT_RUN finché non autorizzata l'esecuzione in ambiente controllato.
