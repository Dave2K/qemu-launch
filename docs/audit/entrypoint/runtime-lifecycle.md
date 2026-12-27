# Audit del lifecycle runtime Bash

> Stato: **prima ricostruzione basata sui sorgenti del branch `docs/python-migration-blueprint`**.  
> Baseline esaminata: commit `9d5945a7e03b43dd9c862ec0ff6e8076b280722e`.  
> **Nota di provenienza:** questa baseline è distinta da quella generale dell'audit (`cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`). Il documento è una ricostruzione preliminare storica: non usare le sue osservazioni come evidenze della baseline generale senza prima confrontare i due commit e riallineare la scheda.  
> Questo documento descrive il comportamento osservato nel codice. Non certifica ancora la parità funzionale e non autorizza la sostituzione del launcher Bash.

## 1. Perimetro e sorgenti

Il punto d'ingresso applicativo è `launch.sh`. Il launcher carica moduli da `modules/`, importa una configurazione shell (attualmente `windows.conf` per default) e avvia QEMU.

Sorgenti primari coinvolti nel percorso di avvio:

- `launch.sh`: bootstrap, parsing CLI, caricamento moduli, orchestrazione e invocazione QEMU.
- `modules/logging.sh`, `modules/error_handling.sh`: logging, trap e propagazione degli errori.
- `modules/fallback_config.sh`: default globali, catalogo dei tipi dispositivo, profili e parametri.
- `modules/host_info.sh`, `modules/sw_support.sh`, `modules/misc.sh`: rilevamento host, verifiche e utility operative.
- `modules/vm_config.sh`, `modules/vm_device.sh`: trasformazione della configurazione dichiarata in dispositivi interni.
- `modules/qemu_arguments.sh` e i moduli device: generazione della command line QEMU.
- `modules/hugepages.sh`, `modules/virtiofs.sh`, `modules/swtpm.sh`, `modules/cpu-pinning.sh`, `modules/graphic.sh`, `modules/audio.sh`: preparazione di risorse e opzioni opzionali.
- `tools.sh`, `tools_utils.sh`: interfaccia di gestione post-avvio, separata dal percorso principale di bootstrap.
- `windows.conf`: esempio di configurazione effettivamente caricato dal launcher.

I file in `script-test/` e `script_passtrough/` non sono invocati dal percorso ordinario di `launch.sh` sulla base del grafo di `source` osservato. Vanno sottoposti ad audit separato prima di decidere se integrarli, mantenerli come strumenti esterni o dismetterli.

## 2. Bootstrap e risoluzione della configurazione

Ordine osservato:

1. Calcola `SCRIPT_PATH` dalla posizione di `launch.sh` e `MODULES_PATH` da essa. Il launcher non dipende quindi dalla directory corrente per trovare i moduli.
2. Imposta valori minimi di logging e carica `logging.sh` e `error_handling.sh`.
3. Installa le trap di errore/uscita e registra `SCRIPT_MAIN_PID`.
4. Definisce `die()`, che normalizza il codice di uscita e invia `USR1` al processo principale per propagare errori provenienti da command substitution/subshell.
5. Legge l'opzione `-c`; il valore predefinito è `windows.conf`. Non è definita una CLI generale per nome VM o operazioni create/delete/list.
6. Per un percorso relativo non trovato nella directory corrente, tenta il percorso relativo a `SCRIPT_PATH`. Se il file non esiste termina con errore.
7. Esegue `source` sul file di configurazione e poi su `fallback_config.sh`.

**Implicazione architetturale:** la configurazione Bash è codice eseguibile, non un documento dati. L'equivalente Python non deve eseguire o importare file `.conf` come codice. Il formato TOML proposto deve essere letto come dati, validato contro uno schema e convertito in modelli tipizzati.

La configurazione d'esempio contiene valori di workspace e storage assoluti, risorse CPU/memoria, opzioni QEMU, TPM/VirtIOFS e un array di dichiarazioni dispositivo. Le impostazioni mancanti vengono completate dai default di `fallback_config.sh`.

## 3. Controlli preliminari e caricamento moduli

Prima di caricare i moduli funzionali, `launch.sh` verifica che l'utente appartenga al gruppo `kvm`. In seguito controlla l'eventuale PID file:

- legge il PID tramite `sudo cat`;
- verifica che sia numerico e che `/proc/<pid>` esista;
- risolve `/proc/<pid>/exe`;
- se il binario corrisponde a `qemu-system-*`, rifiuta un secondo avvio;
- se il PID file è obsoleto o non identifica QEMU, lo rimuove tramite sudo.

Carica poi i moduli in un ordine esplicito: HugePages, misc, host info, supporto software, utils, VirtIOFS, CPU pinning, swtpm, grafica, audio, argomenti QEMU, configurazione VM e dispositivi VM. Il modulo input è presente ma il suo caricamento è commentato.

Dopo il caricamento esegue `init_logging`. Il logging può reindirizzare i descrittori standard verso un file e conservarne copie per il ripristino in `cleanup_logging`.

## 4. Sequenza di avvio osservata

Le fasi sono invocate attraverso `run_timed_step`, che registra inizio, durata in millisecondi ed esito. Un errore in una fase è seguito da `die`.

| Ordine | Fase | Responsabilità osservata |
|---:|---|---|
| 1 | Rilevamento hardware host | `detect_host_info` raccoglie informazioni CPU/virtualizzazione, parametri kernel e dati utili al passthrough. |
| 2 | Configurazione VM | `build_vmconfig` interpreta `VM_DEVICE_REQUESTED`, valida tipo/profilo/parametri e popola `VM_CONFIG`. |
| 3 | Configurazione dispositivi | `build_vmdevices` carica dinamicamente `modules/device/*.sh`, converte `VM_CONFIG` in `VM_DEVICES` e invoca gli attach handler per categoria…
