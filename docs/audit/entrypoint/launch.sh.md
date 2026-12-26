# Scheda audit — launch.sh

> Prima ricognizione statica. Baseline: `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`.  
> Stato: IN_PROGRESS. I punti sotto sono osservazioni dal sorgente, non una specifica approvata.

## Identità

- File: `launch.sh`
- Dimensione rilevata: 256 righe.
- Funzioni dichiarate: `die()` (riga 20), `run_timed_step()` (riga 102).
- Interprete: Bash.
- Ruolo dichiarato: entrypoint di avvio VM, caricamento moduli e gestione lifecycle.

## Sequenza osservata

1. Risolve la directory dello script tramite `BASH_SOURCE` e imposta `MODULES_PATH`.
2. Inizializza variabili minime del logger e carica `logging.sh` ed `error_handling.sh`.
3. Installa error handling e trap USR1.
4. Definisce `die()` per propagare errori anche dalle command substitution.
5. Legge `-c` con `getopts`; il default è `windows.conf`.
6. Se il percorso relativo non esiste nella directory corrente, tenta accanto allo script.
7. Verifica esistenza della configurazione e la esegue con `source`.
8. Carica `fallback_config.sh`.
9. Verifica appartenenza al gruppo `kvm`.
10. Controlla un eventuale PID file e verifica `/proc/<pid>/exe`; elimina il PID file considerato obsoleto.
11. Carica i moduli runtime, quindi inizializza il logging.
12. Definisce `run_timed_step()` per misurare e registrare la durata delle fasi.
13. Valida `VM_OS_TYPE`.
14. Esegue rilevamento host, build configurazione VM e build dispositivi.
15. Verifica privilegi, dipendenze, moduli kernel, ambiente e cleanup precedente.
16. Prepara HugePages, argomenti QEMU, VirtIOFS, TPM e permessi device.
17. Registra gli argomenti in `qemu_args.txt`.
18. Avvia QEMU e gestisce due percorsi: daemon e foreground.
19. In daemon attende il PID e avvia un watcher che richiama `cleanup_all` alla terminazione di QEMU.
20. In foreground registra l'esito e termina con il relativo exit code.

## Funzioni rilevate

### `die(status=1)`

- Normalizza il codice di uscita.
- Invia USR1 al PID principale registrato in `SCRIPT_MAIN_PID`.
- Termina il processo corrente.
- Da verificare: inizializzazione e proprietà di `SCRIPT_MAIN_PID`, comportamento se vuoto/non valido, interazione con trap e command substitution.

### `run_timed_step(label, command...)`

- Registra l'operazione.
- Esegue il comando ricevuto.
- Calcola durata in millisecondi usando `date +%s%N`.
- Restituisce lo status del comando.
- Da verificare: preservazione degli argomenti, comportamento con funzioni, segnali, comandi che terminano la shell e clock non monotonic.

## Variabili e risorse da tracciare

- Percorsi: `SCRIPT_PATH`, `MODULES_PATH`, `config_file`.
- Logging: `SCRIPT_LOG_ENABLED`, `SCRIPT_LOG_LEVEL`, `SCRIPT_LOG_TO_CONSOLE`.
- Stato/errori: `SCRIPT_MAIN_PID`, `SCRIPT_CLEANUP_READY`, `exit_code`.
- Config e QEMU: `VM_OS_TYPE`, `QEMU_PID_PATHFILE`, `QEMU_BIN_PATHFILE`, `QEMU_DAEMONIZE`, `QEMU_LOG_ENABLED`, `QEMU_LOG_STDOUTERR_PATHFILE`, `QEMU_REQUIRE_SUDO`, `SUDO_CMD`.
- Array: `qemu_arguments`.
- File generato: `${SCRIPT_PATH}/qemu_args.txt`.
- Altre risorse: PID file, processo QEMU, watcher, socket e risorse create dai servizi.

L'elenco è preliminare: completare con tutte le letture/scritture e le variabili indirette dei moduli caricati.

## Rischi e domande aperte

- `windows.conf` viene eseguito come codice shell: quali costrutti usa e quali sono indispensabili?
- Il PID file viene rimosso quando non identifica un eseguibile QEMU: come evitare race e rimozione di un file appartenente a un'altra sessione?
- Il watcher usa `kill -0`: come viene verificata l'identità del processo oltre al PID?
- La pulizia è eseguita da trap, watcher o `cleanup_all`: qual è l'unico proprietario di ciascuna risorsa?
- Il file `qemu_args.txt` è prodotto a ogni avvio: è diagnostica, requisito operativo o residuo? Verificare chi lo legge.
- L'avvio daemon attende il PID con tentativi temporizzati: definire timeout, readiness e comportamento se QEMU esce prima.
- Il percorso foreground e daemon hanno contratti di terminazione differenti: formalizzarli.

## Test da definire

- [ ] CLI senza argomenti e con `-c`.
- [ ] Config relativa nella cwd, relativa accanto allo script, assoluta e inesistente.
- [ ] Config non valida o che termina durante il source.
- [ ] Utente senza gruppo KVM.
- [ ] PID file valido, obsoleto, non numerico e riferito a processo non QEMU.
- [ ] Fallimento di ogni fase temporizzata.
- [ ] Fallimento di ogni servizio dopo la creazione parziale delle risorse.
- [ ] QEMU foreground: exit 0 e non-zero.
- [ ] QEMU daemon: PID creato, PID non creato, QEMU che termina presto.
- [ ] Segnali USR1, INT, TERM ed EXIT nelle varie fasi.
- [ ] Cleanup invocato una sola volta e nessuna risorsa orfana.

## Destinazione architetturale candidata

- bootstrap e CLI → `interfaces/cli.py` e `core/bootstrap.py`;
- orchestrazione e stato → `core/lifecycle.py`;
- processi e PID → `core/process.py` / `qemu/process.py`;
- configurazione → `config/loader.py`;
- logging → `core/logging.py`;
- QEMU arguments → `qemu/arguments/`.

Queste destinazioni sono ipotesi da convalidare, non decisioni finali.
