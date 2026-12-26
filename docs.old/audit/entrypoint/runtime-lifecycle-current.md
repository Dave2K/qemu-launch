# Lifecycle runtime corrente — analisi statica

## Provenienza e stato

- Repository: `Dave2K/qemu-launch`
- Branch: `fix/runtime-lifecycle-safety`
- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Fonte primaria: `launch.sh`, `modules/error_handling.sh`, `modules/process_manager.sh`, `modules/misc.sh`, `modules/hugepages.sh`, `modules/virtiofs.sh`, `modules/swtpm.sh`.
- Tipo di evidenza: **statica** (lettura del codice).
- Test runtime: non eseguiti durante questa ricognizione. Il documento non certifica un'esecuzione reale. Inventario statico comandi esterni: 406 call site su 49 file Bash/Python; test non eseguiti.

## 1. Bootstrap e caricamento

1. `launch.sh` determina la root usando `BASH_SOURCE[0]`, quindi individua `config/load_defaults.py`.
2. Richiede Python 3 e il loader; il loader legge e valida `config/defaults.json`, emettendo assegnazioni Bash quotate con `shlex.quote`.
3. Il launcher applica le assegnazioni con `eval`. La validazione e il quoting del loader riducono il rischio legato ai default, ma non rendono sicuro un file VM arbitrario.
4. Installa inizialmente logging ed error handling minimi e definisce `die()`, che usa USR1 per propagare errori dalle command substitution alla shell principale.
5. Richiede esplicitamente `-c <config_file>`; non seleziona un profilo predefinito. Risolve il percorso relativo prima nella directory corrente e poi accanto allo script.
6. Esegue `source` del file di configurazione VM. Il file è quindi codice Bash con i privilegi del processo: va considerato input fidato.
7. Carica `fallback_config.sh`, `process_manager.sh` e i moduli runtime. `input.sh` è presente ma il suo caricamento è commentato.
8. Inizializza il logging configurato.

## 2. Sequenza di preparazione

La sequenza osservata nel launcher è:

1. Validazione di `VM_OS_TYPE` (WINDOWS, LINUX, MACOS).
2. Rilevamento host (`detect_host_info`).
3. Parsing delle richieste dispositivi in `VM_CONFIG` (`build_vmconfig`).
4. Materializzazione di dispositivi/controller in `VM_DEVICES` (`build_vmdevices`).
5. Verifica sudo senza password.
6. Verifica dipendenze.
7. Verifica/caricamento moduli kernel KVM e, se VirtIOFS è abilitato, `virtiofs` e `vhost`.
8. Verifica interattiva dell'ambiente e dei permessi.
9. Rilevamento e gestione di un'eventuale istanza QEMU già attiva.
10. Attivazione della cleanup trap per le risorse runtime del nuovo avvio.
11. Pulizia preventiva dei residui.
12. Preparazione HugePages (se abilitate).
13. Composizione degli argomenti QEMU.
14. Avvio di virtiofsd (se abilitato).
15. Avvio di swtpm (se abilitato).
16. Verifica/riparazione interattiva dei permessi dei device configurati.
17. Riepilogo VM e scrittura degli argomenti in `qemu_args.txt` nella root del repository.
18. Impostazione di `umask 0007`, creazione della directory del socket SPICE se configurato e invocazione di QEMU.

## 3. Gestione istanza già attiva

Il PID file non è considerato sufficiente per identificare un processo.

- Un PID file simbolico viene rifiutato.
- Se il PID è leggibile, `qemu_process_matches_vm` verifica che il processo sia vivo e non zombie, che l'eseguibile sia `qemu-system-*), e che command line `-name` e `-pidfile` corrispondano alla VM e al percorso configurati.
- Se il PID file manca/non è valido o il PID non corrisponde, il launcher cerca i processi QEMU tramite `pgrep` e filtra ciascun candidato con la stessa verifica.
- Una singola corrispondenza consente il ripristino del PID file; nessuna corrispondenza consente di gestire residui; più corrispondenze interrompono l'avvio.
- Se il guest risulta `shutdown` ma QEMU è ancora vivo, l'utente può chiedere QMP `quit`.
- Per una VM attiva, l'utente può aprire Remote Viewer (se configurato), chiedere lo shutdown guest o uscire senza modifiche.
- Lo shutdown ordinario invia QMP `system_powerdown`, attende lo stato guest `shutdown`, invia `quit` e attende la fine del processo. Se QEMU resta attivo, chiede conferma esplicita prima di procedere con cleanup/SIGTERM.
- L'identità non verificabile è trattata in modo conservativo: il launcher non termina né rimuove risorse che potrebbero appartenere a un altro processo.

## 4. QMP e identità processo

`modules/process_manager.sh` implementa:
- lettura della command line da `/proc/<pid>/cmdline`;
- verifica dello stato zombie da `/proc/<pid>/stat`;
- verifica di eseguibile, `-name` e `-pidfile`;
- ripristino del PID file solo dopo verifica, rifiutando symlink e contenuti incoerenti;
- ricerca di candidati tramite `pgrep -f qemu-system-`;
- client Python inline per socket Unix QMP con greeting, `qmp_capabilities`, `system_powerdown`, `query-status` e `quit`.

I client QMP usano timeout socket di 4 secondi. Il test `tests/test_qmp_runtime.sh` fornisce un server socket mock e verifica i tre comandi; il test non è stato eseguito in questa ricognizione.

## 5. Modalità QEMU e watcher

### QEMU foreground (`QEMU_DAEMONIZE=false`)

- Se `QEMU_LOG_ENABLED=true`, gli argomenti includono `-D` e `-d guest_errors` e stdout/stderr vengono rediretti al file persistente configurato.
- Se `QEMU_LOG_ENABLED` è diverso da `true`, gli argomenti persistenti `-D/-d` non vengono aggiunti, ma stdout/stderr sono comunque catturati in un file temporaneo per mostrare gli errori; nei percorsi di successo il file viene rimosso.
- Il launcher attende direttamente il processo QEMU.
- Al ritorno di QEMU imposta `SCRIPT_PRE_QEMU_CLEANUP=true`, perché il guest non è più attivo.
- La trap EXIT esegue `cleanup_all` se la fase di cleanup è stata abilitata.
- Il codice di uscita QEMU viene propagato; eventuali messaggi catturati vengono mostrati.

### QEMU daemonizzato (`QEMU_DAEMONIZE=true`)

- La distinzione `QEMU_LOG_ENABLED` resta valida: log persistente quando true; cattura temporanea stdout/stderr quando false.
- Il launcher invoca QEMU con `-daemonize` e attende il PID file.
- Verifica l'identità del processo prima di considerare valido il PID.
- Avvia un watcher in subshell, con trap disabilitate e HUP ignorato. Il watcher verifica periodicamente il processo.
- Se il processo termina con identità sicuramente assente/mismatch (status 1), il watcher attiva la pulizia; se l'identità non è verificabile (status 2), sospende la pulizia automatica.
- Il launcher principale non deve terminare la VM appena avviata.
- Se Remote Viewer è abilitato, attende il socket/endpoint SPICE, apre il viewer e lascia QEMU in background quando il viewer si chiude.
- Se Remote Viewer non è abilitato, il launcher termina lasciando la gestione del cleanup al watcher.

## 6. Cleanup e risorse

`cleanup_all` in `modules/misc.sh`:
1. Legge il PID file QEMU e verifica l'identità prima di inviare SIGTERM.
2. Attende la terminazione con timeout.
3. Se il processo resta attivo o l'identità non è verificabile, conserva PID file e risorse runtime e rinvia la pulizia.
4. Se QEMU è assente/terminato, rimuove il PID file e richiama cleanup HugePages, virtiofsd e swtpm.
5. Rimuove i socket QMP, monitor e SPICE configurati; tenta di rimuovere la directory SPICE vuota.
6. Propaga un codice di errore se una pulizia fallisce; l'assenza del PID file fuori dalla fase pre-QEMU è gestita conservativamente.

Risorse/effetti host individuati:
- HugePages: lock `/run/lock/qemu-launch-hugepages.lock`, scrittura su `/proc/sys/vm/nr_hugepages`, directory `/dev/hugepages`, ownership e mode.
- virtiofsd: directory condivisa host, processo ausiliario, PID file accanto al socket, socket Unix, ownership/mode.
- swtpm: directory stato TPM, processo daemon, PID file, socket Unix e log.
- QEMU: processo, PID file, socket QMP/monitor/SPICE, log e file cattura temporaneo.
- File repository: `qemu_args.txt` viene sovrascritto a ogni preparazione degli argomenti; il file è escluso da Git tramite `.gitignore`.
- Host: possibile caricamento moduli kernel e riparazione interattiva permessi KVM, block device e USB.

## 7. Limiti, rischi e verifiche da completare

- Il file `.conf` viene eseguito con `source`: non è un formato dati isolato. Non caricare configurazioni non fidate.
- `qemu_args.txt` è scritto nella root del repository; verificare se è ignorato da Git e se la posizione è intenzionale.
- I controlli host includono operazioni privilegiate e interattive; le guide operative devono distinguere controlli read-only da modifiche.
- La gestione di QEMU daemonizzato dipende dal watcher: testare chiusura del terminale, crash del launcher, PID file assente, PID riutilizzato e identità non leggibile.
- Verificare che il watcher completi cleanup in caso di fallimento parziale di un servizio ausiliario.
- La terminazione SIGTERM nel cleanup è distinta dallo shutdown ACPI guest; non descrivere la cleanup trap come shutdown guest pulito.
- Testare foreground, daemon senza viewer e daemon con Remote Viewer in ambiente controllato.
- Non è stata eseguita alcuna VM reale e non sono state modificate risorse host durante l'analisi.

## 8. Riferimenti

- `launch.sh`
- `modules/error_handling.sh`
- `modules/process_manager.sh`
- `modules/misc.sh`
- `modules/hugepages.sh`
- `modules/virtiofs.sh`
- `modules/swtpm.sh`
- `tests/test_process_manager.sh`
- `tests/test_qmp_runtime.sh`
- `tests/test_cleanup_all.sh`
