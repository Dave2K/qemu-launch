# Comportamento operativo — baseline auditata

## Provenienza e limiti

- Repository: `Dave2K/qemu-launch`
- Branch analizzato: `fix/runtime-lifecycle-safety`
- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Evidenza: lettura statica di launcher, moduli runtime, configurazioni e test.
- Test runtime: non eseguiti. Nessuna VM, QEMU, virtiofsd o swtpm è stata avviata durante questa review.

Questa scheda è una fotografia statica del comportamento implementato alla baseline indicata, non una descrizione certificata dell'HEAD attuale di `main`. Non è una procedura di installazione, non certifica la compatibilità con una release QEMU e non sostituisce la review degli effetti host. Per le note operative aggiornate vedere [operations.md](../operations.md).

## Avvio e configurazione

1. `launch.sh` carica i default da `config/defaults.json` tramite `config/load_defaults.py`.
2. Le assegnazioni prodotte dal loader vengono applicate con `eval`.
3. Il launcher richiede esplicitamente `-c <config_file>`; non seleziona un profilo predefinito.
4. Il file VM viene caricato con `source`: `.conf` è codice Bash eseguibile e deve essere considerato input fidato.
5. `modules/fallback_config.sh` completa i valori e costruisce i default dei device.
6. Le richieste `VM_DEVICE_REQUESTED` sono tokenizzate separando gli spazi; il parser non interpreta quoting/escape e non preserva path con spazi. I limiti e le incongruenze della allow-list sono descritti in [OBS-025](findings/code-observations.md#obs-025--parser-device-non-quote-aware-e-senza-schema-dei-valori) e [OBS-030](findings/code-observations.md#obs-030--schema-dei-device-richiesti-non-allineato-ai-builder).

## Logging

Il controllo globale è la stringa esatta `LOG_ENABLED=true`. Qualsiasi altro valore entra nel ramo di disabilitazione.

| Componente | Quando `LOG_ENABLED=true` | Quando è diverso da `true` |
|---|---|---|
| Script | Si applicano le opzioni specifiche di file, console e livello. | `SCRIPT_LOG_ENABLED=false` e `SCRIPT_LOG_TO_CONSOLE=false`. |
| Log interno QEMU | `QEMU_LOG_ENABLED` può aggiungere `-D` e `-d guest_errors`. | `QEMU_LOG_ENABLED=false`; gli argomenti `-D/-d` non vengono aggiunti. |
| stdout/stderr QEMU | Rediretti al file persistente `QEMU_LOG_STDOUTERR_PATHFILE`. | Catturati comunque in un file temporaneo; il file è rimosso nei percorsi gestiti di successo e mostrato nei percorsi di errore. |
| virtiofsd | Usa il livello `VIRTIOFSD_LOG_LEVEL` configurato. | Il livello viene impostato a `off`. |
| swtpm | Scrive nel path `SWTPM_LOG_PATHFILE`. | Il target del log viene impostato a `/dev/null`. |

Il log interno QEMU (`-D/-d`) e la redirezione stdout/stderr sono due canali distinti. Disabilitare il primo non elimina la cattura temporanea usata per diagnosticare un errore di avvio. Questa distinzione corregge l'affermazione troppo ampia presente nella nota legacy [operations.md storico](../../docs.old/operations.md) (DOC-009).

L'opzione virtiofsd `--seccomp=log` resta presente anche quando il logging globale è disabilitato: è un'impostazione del filtro seccomp, non il livello di verbosity.

## Sequenza di preparazione e servizi

La sequenza osservata nel launcher è:

1. rilevamento informazioni host;
2. parsing configurazione e costruzione dei device;
3. verifica privilegi, dipendenze, moduli kernel e ambiente;
4. gestione di un'eventuale VM già attiva;
5. cleanup dei residui precedenti;
6. allocazione HugePages, se abilitata;
7. composizione dell'array di argomenti QEMU;
8. avvio di virtiofsd, se abilitato;
9. avvio di swtpm, se abilitato;
10. verifica/riparazione interattiva dei permessi dei dispositivi;
11. invocazione QEMU.

I builder VirtIOFS e TPM compongono gli argomenti prima dell'avvio dei rispettivi servizi. I socket devono però essere disponibili prima dell'invocazione QEMU. La distinzione è statica e non prova che i servizi si avviino correttamente.

## Risorse host e servizi ausiliari

### HugePages

- Il launcher legge e modifica `/proc/sys/vm/nr_hugepages`.
- Le operazioni di lettura/modifica sono serializzate con `/run/lock/qemu-launch-hugepages.lock`.
- Il lock viene predisposto con proprietario `root:kvm` e permessi `0660`.
- La prenotazione richiesta e il numero effettivamente allocato sono mantenuti separatamente.
- Il lock coordina le istanze qemu-launch, non strumenti esterni che modifichino lo stesso contatore.

### VirtIOFS

- La directory condivisa viene creata, assegnata all'utente/gruppo corrente e impostata a `0770`; non viene applicato un `chown -R` ai contenuti.
- virtiofsd viene avviato in background con `--sandbox=none`, `--seccomp=log` e il livello di log configurato.
- Il socket viene assegnato a `$USER:kvm` e impostato a `0660`.
- Il PID file è associato al path del socket. Il cleanup verifica eseguibile e command line prima di terminare il processo; in caso di identità incerta conserva PID e socket.

**Nota di sicurezza:** `--sandbox=none` disabilita il sandbox di virtiofsd; `--seccomp=log` registra le syscall non previste senza bloccarle. Sono scelte effettive del codice, non una certificazione del livello di isolamento.

### swtpm

- La directory dello stato TPM viene creata con permessi `0700`.
- swtpm viene avviato in modalità daemon con socket Unix e PID file.
- Il socket viene impostato a `0600`.
- Il cleanup verifica PID, eseguibile e socket atteso prima di inviare SIGTERM; se il processo non è verificabile o non termina, conserva le risorse.

## Identità QEMU, QMP e cleanup

- Il PID file non è considerato sufficiente da solo: il process manager verifica eseguibile `qemu-system-*`, `-name` e percorso `-pidfile`.
- QMP espone `system_powerdown`, `query-status` e `quit`. Lo shutdown del guest e la chiusura del processo QEMU sono operazioni distinte.
- In modalità daemon il launcher verifica il PID e avvia un watcher che controlla l'identità QEMU e demanda il cleanup alla terminazione.
- Il cleanup automatico invia SIGTERM solo dopo aver verificato l'identità; non invia SIGKILL.
- Se il PID o l'identità non sono verificabili, il cleanup conserva i file runtime e le risorse potenzialmente in uso.
- La pulizia HugePages, virtiofsd e swtpm viene differita se QEMU potrebbe essere ancora attivo.

Il menu di `tools.sh` contiene anche un'operazione manuale di terminazione QEMU. Il relativo percorso di escalation a SIGKILL ha una finestra di race statica da verificare (OBS-015); non va confuso con il cleanup automatico.

## Permessi e passthrough

- Il launcher non applica un `chmod 0666` generalizzato ai device USB.
- `fix_permissions` può proporre correzioni puntuali per i device USB e block, con proprietario/gruppo e permessi specifici.
- Le procedure in `script_passtrough/` e gli script GPU legacy in `script-test/` non sono invocati dal launcher; possono modificare GRUB, initramfs, moduli kernel e configurazioni host. Non sono state eseguite e non sono approvate da questa scheda.

## Test e limiti residui

La suite `tests/run_linux_suite.sh` controlla sintassi Bash, compilazione Python e test Bash con mock. I test censiti restano `NOT_RUN` in questa review; il caso zombie in `test_process_manager.sh` non esercita il PID previsto (OBS-031). Restano inoltre da verificare con fixture l'allocazione dei controller/IOThread, l'esaurimento delle porte SATA, la propagazione degli errori dei builder, la allow-list device e il logging VirtIOFS (OBS-013, OBS-030–OBS-034); la persistenza dell'artefatto locale è registrata in OBS-035.

Riferimenti principali: [lifecycle runtime](entrypoint/runtime-lifecycle-current.md), [effetti host](host-effects-current.md), [moduli runtime](modules/runtime-modules-current.md), [osservazioni codice](findings/code-observations.md), [inventario test](inventories/test-cases.csv).
