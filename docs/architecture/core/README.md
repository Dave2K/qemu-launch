# Core: stato e ciclo di vita della VM

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Responsabilità

Il core coordina il ciclo di vita della macchina virtuale e mantiene uno stato coerente tra launcher, processo QEMU e servizi ausiliari.

Responsabilità previste:
- modello dello stato della VM e transizioni consentite;
- orchestrazione delle fasi di preparazione, avvio, arresto e cleanup;
- coordinamento dei servizi TPM, VirtIOFS e HugePages;
- gestione delle risorse acquisite e rilascio in ordine inverso;
- gestione di timeout, segnali, errori parziali e avvii incompleti;
- logging strutturato e diagnostica correlata a una sessione VM.

## Lifecycle da preservare

Il comportamento attuale di `launch.sh` comprende, in ordine generale:
1. caricamento configurazione e fallback;
2. controllo gruppo KVM e rilevamento di un eventuale processo già attivo;
3. caricamento moduli e inizializzazione logging;
4. rilevamento hardware e costruzione configurazione/dispositivi;
5. verifica privilegi, dipendenze, moduli kernel e ambiente;
6. cleanup di residui precedenti;
7. preparazione HugePages;
8. costruzione argomenti QEMU;
9. inizializzazione VirtIOFS e TPM;
10. correzione/verifica permessi dispositivi;
11. riepilogo e avvio QEMU;
12. acquisizione PID e sorveglianza del processo in modalità daemon;
13. cleanup al termine.

L'ordine effettivo e le dipendenze devono essere confermati con test e analisi di tutti i percorsi d'errore prima di codificarli.

## Modello di stato proposto

Stati concettuali: `DEFINED`, `VALIDATING`, `PREPARING`, `STARTING`, `RUNNING`, `STOPPING`, `STOPPED`, `FAILED`.

Le transizioni devono essere esplicite. Non considerare `RUNNING` la VM solo perché il processo è stato creato: verificare il processo e, quando disponibile, la disponibilità QMP e lo stato della macchina.

## Contratti

- Ogni fase restituisce un risultato strutturato o solleva un'eccezione di dominio.
- Ogni risorsa avviata registra immediatamente la propria azione di cleanup.
- Cleanup idempotente: può essere invocato più volte senza danneggiare lo stato.
- Il cleanup di una risorsa non deve cancellare risorse non appartenenti alla sessione corrente.
- PID file e socket devono essere verificati rispetto al processo/istanza, non considerati attendibili per la sola esistenza.
- I timeout sono configurabili e producono diagnostica specifica.

## Processi

Usare un wrapper dedicato basato su `subprocess` con argomenti passati come sequenza, `shell=False` per impostazione predefinita, gestione esplicita di stdout/stderr, timeout e segnali. Evitare di distribuire chiamate dirette a `subprocess` in tutti i moduli.

## Criteri di accettazione

- Avvio foreground e daemon coerenti con il comportamento supportato attuale.
- Arresto da guest, menu host e chiusura del viewer gestiti senza processi orfani.
- Reboot guest distinto da shutdown definitivo.
- Errore in ogni fase: rilascio delle sole risorse già acquisite.
- PID/socket obsoleti rilevati senza terminare processi estranei.
- Doppio avvio della stessa VM impedito in modo race-safe.
- Log essenziali e verbosi disponibili senza cambiare il risultato delle operazioni.
