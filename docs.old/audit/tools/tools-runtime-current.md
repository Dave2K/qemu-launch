# Strumenti runtime QEMU — analisi statica corrente

## Provenienza e stato

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- File: `tools.sh`, `tools_utils.sh`, `modules/process_manager.sh`.
- Evidenza: statica. Non è stata avviata una VM né aperta una sessione monitor.

## 1. Ruolo

`tools.sh` è un entrypoint secondario, separato da `launch.sh`. Richiede `-c <config_file>`, carica default JSON, esegue il file VM con `source`, carica fallback e process manager, verifica il socket monitor e presenta un menu interattivo.

Il menu principale espone:
1. collegamento/rimozione dispositivi USB;
2. shutdown guest;
3. terminazione del processo QEMU;
4. informazioni QEMU;
5. ripresa/focus della finestra QEMU;
6. uscita.

`tools_utils.sh` contiene funzioni di verifica PID, permessi monitor, invio comandi monitor e raccolta informazioni.

## 2. Identità QEMU

`check_qemu_pid()`:
- richiede un PID file;
- legge e valida il PID numerico;
- chiama `qemu_process_matches_vm`, quindi verifica eseguibile, nome VM e percorso PID file;
- distingue identità non verificabile da processo estraneo/assente.

Il PID file da solo non è sufficiente.

## 3. Monitor QEMU e USB

- `verify_usb_permissions()` controlla appartenenza al gruppo `kvm`, esistenza del socket monitor, permessi e gruppo del socket.
- Se il socket non ha permessi/gruppo attesi, propone correzioni interattive con `sudo chown` e `sudo chmod`.
- `qemu_monitor_cmd()` usa `socat` su socket Unix del monitor; per comandi contenenti `usb-host` esegue prima la verifica dei permessi.
- Il menu USB legge `lsusb` e `info usb` dal monitor, poi consente di selezionare un device host o guest.
- Per un device host, `handle_usb_select()` estrae bus/device/vendor/product e invia HMP `device_add usb-host,...`.
- In caso di errore di accesso, la funzione annidata `fix_usb_device_permissions()` esegue `sudo chown root:kvm`, `sudo chmod 660` e `sudo udevadm trigger` sul nodo `/dev/bus/usb/BBB/DDD`, poi ritenta.
- Per rimuovere un device guest usa `device_del`, ricavando l'ID dalla riga del monitor o tentando fallback su Port/Bus.

Le correzioni dei permessi modificano lo stato host e devono essere descritte come operazioni privilegiate, non come semplice diagnostica.

## 4. Arresto

### Shutdown guest

`guest_shutdown()`:
1. verifica l'identità QEMU;
2. invia QMP `system_powerdown`;
3. attende fino al timeout lo stato guest `shutdown`;
4. invia QMP `quit`;
5. attende la terminazione del processo;
6. se il timeout scade, restituisce errore e non invia automaticamente segnali.

### Terminazione processo

`terminate_qemu()`:
- chiede conferma esplicita;
- invia SIGTERM al PID verificato;
- attende fino al timeout;
- se il processo resta attivo, avvisa del rischio perdita dati e chiede conferma separata per SIGKILL;
- non esegue in questa funzione il cleanup completo delle risorse ausiliarie.

Non descrivere `terminate_qemu` come shutdown guest pulito.

## 5. Diagnostica

`tools_utils.sh` fornisce:
- stampa argomenti dal `/proc/<pid>/cmdline`;
- uptime calcolato a partire da `stat -c %Y /proc/<pid>`;
- CPU via HMP `info cpus`;
- memoria via `info balloon`;
- storage via `info block`;
- rete via `info network`;
- USB/PCI via `info usb` e `info pci`;
- chardev/monitor/SPICE/TPM via `info chardev`.

La diagnostica dipende dal testo HMP e dai formati restituiti dalla versione QEMU: le estrazioni devono essere verificate sulle versioni supportate.

## 6. Limiti e verifiche residue

- `tools.sh` usa sia HMP sia QMP: mantenere distinti i due protocolli nella documentazione.
- Alcune operazioni monitor sono costruite come stringhe e passate a `socat`; verificare quoting e gestione dei caratteri speciali.
- La rimozione device tramite Port/Bus è un fallback da verificare su output QEMU reale.
- La verifica dei permessi socket usa controlli semplificati; la compatibilità con socket già aperti e ownership deve essere testata.
- La terminazione SIGTERM/SIGKILL non sostituisce cleanup HugePages/virtiofsd/swtpm.
- Verificare che il menu gestisca processi terminati durante le operazioni e PID riutilizzati.
- Nessun comando di hotplug, chmod/chown o udevadm è stato eseguito durante l'audit.

## Riferimenti

- `tools.sh`
- `tools_utils.sh`
- `modules/process_manager.sh`
