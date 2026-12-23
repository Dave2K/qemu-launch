# qemu-launch

Script Bash per preparare e avviare macchine virtuali QEMU/KVM tramite configurazioni
`.conf`. Il progetto costruisce gli argomenti QEMU a partire dalla configurazione della
VM e gestisce componenti ausiliari come VirtIOFS e swtpm.

## Requisiti

- Linux con KVM disponibile.
- QEMU (incluso il binario `qemu-system-*` adatto al guest).
- Bash.
- Appartenenza dell'utente al gruppo `kvm`.
- Dipendenze aggiuntive in base alle funzionalità abilitate: `virtiofsd`, `swtpm`,
  SPICE, OVMF/UEFI e strumenti di supporto.

L'utente deve effettuare un nuovo login dopo essere stato aggiunto al gruppo `kvm`.

## Avvio

Dalla directory del progetto:

```bash
./launch.sh
```

Per usare un file di configurazione differente:

```bash
./launch.sh -c percorso/della-vm.conf
```

I percorsi relativi del file di configurazione vengono risolti prima rispetto alla
directory corrente e, se non trovato, rispetto alla directory dello script.

## Configurazione della VM

La configurazione è un file Bash `.conf` caricato con `source`: contiene quindi
assegnazioni e array Bash, non un formato dati isolato. Usare soltanto file di
configurazione fidati.

`windows.conf` è un esempio di configurazione. Le opzioni principali comprendono:

- workspace e percorsi di storage;
- memoria e topologia CPU;
- binario QEMU e modalità di esecuzione;
- firmware UEFI, CPU e macchina virtuale;
- TPM software (`SWTPM_*`);
- condivisione VirtIOFS (`VIRTIOFS_*`);
- dispositivi virtuali tramite `VM_DEVICE_REQUESTED`.

I dispositivi vengono richiesti nell'array `VM_DEVICE_REQUESTED`; la sintassi dei
singoli elementi dipende dal tipo. Per i dettagli sullo storage consultare
[`docs/drive.md`](docs/drive.md), [`docs/nvme.md`](docs/nvme.md) e
[`docs/bus_object.md`](docs/bus_object.md).

## Logging

Il controllo globale è `LOG_ENABLED` nel file `.conf`:

```bash
LOG_ENABLED=false
```

- `true`: lascia attive le impostazioni di logging dei singoli componenti.
- `false`: disabilita il logging dello script (file e console), l'output di log QEMU,
  la verbosity di virtiofsd e il file di log di swtpm.

Il valore attivo è la stringa esatta `true`; qualsiasi altro valore viene trattato
come disabilitato. Per riabilitare il logging globale impostare `LOG_ENABLED=true`.
Le opzioni specifiche dei componenti restano utili quando il logging globale è attivo.

**Eccezione:** `--seccomp=log` di virtiofsd non è un normale logger applicativo e
non viene modificato da `LOG_ENABLED`. È una modalità collegata al filtro seccomp;
cambiarla può modificare il comportamento di sicurezza/compatibilità.

## Permessi e sicurezza

- L'utente deve appartenere al gruppo `kvm`.
- Il socket VirtIOFS viene creato con permessi `0660` e gruppo `kvm`: il processo
  che deve accedervi deve avere i permessi di gruppo appropriati.
- Non viene più applicato `chmod 0666` indiscriminatamente ai device USB e non viene
  installata una regola udev generalizzata per renderli accessibili a tutti. Per il
  passthrough USB configurare regole udev mirate al dispositivo e agli utenti/gruppi
  autorizzati.
- Le procedure di cleanup di QEMU, swtpm e virtiofsd validano il PID e, per i daemon
  ausiliari, verificano l'identità del processo prima di terminarlo. Se l'identità non
  può essere verificata, i file PID/socket vengono conservati per evitare di rimuovere
  risorse potenzialmente appartenenti a un altro processo.

## Test e validazione

Il workflow GitHub Actions `.github/workflows/validate-shell.yml` contiene controlli
di sintassi Bash e Python. Questi controlli non sostituiscono test runtime: prima di
usare o integrare modifiche, verificare la configurazione reale con QEMU/KVM, swtpm,
virtiofsd e i dispositivi passthrough effettivamente utilizzati.

## Documentazione

- [Storage QEMU `-drive`](docs/drive.md)
- [NVMe in QEMU](docs/nvme.md)
- [Bus e object QEMU](docs/bus_object.md)
- [Note operative, permessi, cleanup e logging](docs/operations.md)
