# Effetti sul sistema host e superficie operativa — baseline corrente

## Provenienza

- Baseline sorgente: `2eed9966793983613aeb767597947670108cf6cc`
- Evidenza: analisi statica di moduli runtime, configurazioni e script di supporto.
- Nessuna procedura privilegiata è stata eseguita durante l'audit.
- Non è una certificazione di sicurezza: identifica operazioni e aree da sottoporre a review.

## 1. Moduli runtime

| Sorgente | Operazione osservata | Risorsa/ambito | Condizione |
|---|---|---|---|
| `modules/host_info.sh` | Lettura di `/proc/cpuinfo`, `/proc/cmdline`, `/sys/kernel/iommu_groups`, `/proc/modules`, `/etc/os-release`; possibile `sudo dmesg`. | Stato host, sola lettura. | Rilevamento host. |
| `modules/sw_support.sh` | `sudo modprobe` per KVM e, se abilitato, `virtiofs` e `vhost`. | Moduli kernel host. | Verifica moduli; alcuni moduli possono essere caricati. |
| `modules/misc.sh:check_environment` | `sudo usermod -aG kvm`, `chown root:kvm`, `chmod 0660`, creazione directory HugePages e permessi. | Gruppi utente, `/dev/kvm`, directory HugePages. | Interattivo, su consenso e condizioni rilevate. |
| `modules/misc.sh:fix_permissions` | `chown/chmod` su device USB, block device `/dev/*` e `/dev/kvm`. | Dispositivi host. | Interattivo, su consenso e device richiesti dalla VM. |
| `tools.sh`, `tools_utils.sh` | Possibile `chown/chmod` del socket monitor; correzione USB con `chown root:kvm`, `chmod 660` e `udevadm trigger` su `/dev/bus/usb/BBB/DDD`. | Socket monitor e nodi device USB host. | Verifica permessi e hotplug USB interattivi. |
| `modules/misc.sh:cleanup_all` | SIGTERM QEMU solo dopo verifica identità; rimozione PID file/socket; cleanup servizi e HugePages. | Processi e risorse runtime della VM. | Trap EXIT, watcher o flusso di arresto. |
| `modules/hugepages.sh` | `sudo touch/chown/chmod` lock, scrittura `/proc/sys/vm/nr_hugepages`, creazione e modifica `/dev/hugepages`. | Contatore globale HugePages e directory host. | `HUGEPAGES_ENABLED=true`. |
| `modules/virtiofs.sh` | Creazione directory condivisa; `chown` e `chmod 770`; avvio/terminazione virtiofsd; gestione PID/socket. | Directory host condivisa e processo ausiliario. | `VIRTIOFS_ENABLED=true`. |
| `launch.sh:530` | Scrittura e sovrascrittura di `qemu_args.txt` con l'array completo degli argomenti QEMU. | File ignorato da Git nella directory del launcher; non rimosso dal codice. | Ogni avvio dopo la composizione degli argomenti; possibili sovrascritture concorrenti. |
| `modules/swtpm.sh` | Creazione directory stato TPM, `chmod 700`, avvio/terminazione swtpm e gestione PID/socket/log. | Stato persistente TPM e processo ausiliario. | `SWTPM_ENABLED=true`. |
| `modules/utils.sh:fix_kvm_perms` | `chown -R $USER:$USER "$WORKSPACE_PATH"` oltre a permessi KVM/HugePages. | Intero workspace, ricorsivamente. | La ricerca nel branch corrente ha trovato solo la dichiarazione, nessun chiamante. Non risulta nel flusso runtime osservato; non eseguirla. |

## 2. Servizi ausiliari e isolamento

### virtiofsd

Il path `VIRTIOFSD_LOG_PATHFILE` è definito nel fallback ma non viene passato al daemon; stdout/stderr di virtiofsd sono rediretti a `/dev/null`. Il messaggio di debug che stampa il path non dimostra che il file venga scritto.

Il comando di avvio costruisce opzioni tra cui:
- `--shared-dir` e `--socket-path`;
- `--cache=auto`;
- `--sandbox=none`;
- `--seccomp=log`;
- `--allow-direct-io`, `--writeback`;
- `--thread-pool-size` basato su `nproc`.

**Osservazione di sicurezza:** `--sandbox=none` disabilita il sandbox del daemon e `--seccomp=log` seleziona la modalità log, non una modalità di blocco. È una scelta implementata che va documentata esplicitamente e rivalutata in una review di sicurezza. Non cambiarla in questa attività documentale.

La directory condivisa è impostata a `770` e assegnata all'utente/gruppo corrente. La directory condivisa espone al guest i contenuti del path host configurato: il perimetro del path è quindi una decisione di sicurezza rilevante.

### swtpm

- Directory di stato TPM creata con permessi `700`.
- Processo avviato in modalità daemon con socket Unix e PID file.
- La pulizia controlla identità del processo tramite eseguibile e command line prima di inviare SIGTERM; se l'identità non è verificabile conserva PID/socket.

### HugePages

- Il lock globale protegge l'aggiornamento read/modify/write del contatore.
- Il contatore `nr_hugepages` è una risorsa host globale, non isolata per singola VM.
- Il codice tiene traccia del numero di pagine riservate e sottrae la propria prenotazione durante cleanup.
- Le verifiche dinamiche richiedono un host Linux dedicato; non vanno simulate sull'host di lavoro.

## 3. Script host non caricati dal launcher

### `script_passtrough/`

- `imposta-passthrough.sh`: modifica parametri GRUB, crea file modprobe e modules-load, crea blacklist NVIDIA/nouveau, rigenera initramfs e GRUB.
- `ripristina-normale.sh`: rimuove configurazioni VFIO/blacklist, modifica GRUB e rigenera initramfs/GRUB.
- `check-nvidia.sh`: ispeziona driver e sysfs; è prevalentemente diagnostico.
- Queste procedure non sono caricate dal launcher. L'audit resta read-only: non eseguirle e non provarne il rollback sull'host corrente.

### `script-test/`

- `fix_hdmi_nvidia_only.sh` e `restore_original_gpu_config.sh` modificano blacklist, configurazioni NVIDIA, GRUB e initramfs.
- `vm-virtiofsd-boot.sh` e `vm-virtiofsd-win.sh` sono prototipi che avviano QEMU/virtiofsd e modificano permessi con modalità ampie (incluso `a+rwx` sul socket).
- `system-info.sh` è una raccolta diagnostica prevalentemente read-only; `tools.sh` è un helper legacy che ricerca processi QEMU e dispositivi USB. Gli script Python di parsing/stampa leggono configurazioni, ma non lanciano subprocessi. Nessuno di questi file è caricato automaticamente dal launcher.
- Nessuno di questi script deve essere eseguito automaticamente come parte dei test della documentazione.

## 4. Regole di sicurezza per la documentazione

1. Separare comandi read-only da comandi che modificano host, filesystem, processi o kernel.
2. Dichiarare privilegi richiesti, path toccati, condizioni di esecuzione e rollback.
3. Non pubblicare procedure host come "sicure" senza review e test su macchina dedicata.
4. Non eseguire script di passthrough o prototipi host durante l'audit.
5. Distinguere il cleanup d'emergenza SIGTERM dallo shutdown ACPI richiesto al guest.
6. Registrare esplicitamente opzioni che riducono l'isolamento, come `--sandbox=none`.
7. Non descrivere `fix_kvm_perms` come parte del flusso standard finché non viene trovato un chiamante.

## 5. Verifiche residue

- Review semantica dei 30 side effect statici; nessuna operazione host è stata eseguita.
- Review semantica dei 406 call site statici in `inventories/external-commands.csv`: disponibilità dei binari, pacchetti richiesti, privilegi effettivi, gestione errori e rollback.
- Verifica incrociata dei comandi dinamici e dei wrapper `SUDO_CMD`; l'inventario statico non dimostra che ogni ramo venga eseguito.
- Verifica dei chiamanti di ogni helper con effetti host.
- Analisi dei path condivisi e dei permessi effettivi in runtime.
- Test di cleanup dei servizi con processi fake e failure injection.
- Review specifica di virtiofsd sandbox/seccomp e delle procedure VFIO.
- Verifica dei rollback su host isolato, se in futuro autorizzata.
