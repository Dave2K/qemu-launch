# Servizi e risorse ausiliarie

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Ambito

Servizi che devono essere preparati prima o durante l'avvio di QEMU e rilasciati quando la VM termina:
- TPM software tramite `swtpm`;
- filesystem condiviso tramite `virtiofsd`;
- HugePages;
- eventuali helper o socket richiesti da altre funzionalità.

## Contratto comune

Ogni servizio deve esporre un ciclo di vita esplicito, concettualmente:
- `validate(config)`
- `prepare(context)`
- `start(context)`
- `health_check(context)`
- `stop(context)`
- `cleanup(context)`

Non tutti i servizi richiedono ogni fase; l'interfaccia concreta deve evitare metodi vuoti obbligatori. Le operazioni di stop/cleanup devono essere idempotenti.

## Requisiti

- Tracciare PID, socket, directory e file creati dalla sessione.
- Verificare che un PID appartenga al binario e alla sessione attesi prima di inviare segnali.
- Non rimuovere socket o directory se non appartengono all'istanza corrente.
- Timeout e diagnostica per avvio e health check.
- Cleanup inverso rispetto all'ordine di acquisizione.
- Errori di un servizio devono impedire l'avvio QEMU se il servizio è necessario.
- Distinguere servizi obbligatori da funzionalità opzionali.

## Specifiche per servizio

### swtpm
Preservare configurazione TPM, directory di stato, socket, argomenti QEMU, permessi, avvio e cleanup. Verificare il comportamento con stato TPM preesistente e avvii concorrenti.

### virtiofsd
Preservare percorso host, tag guest, socket, log level, processo e permessi. Verificare che il processo sia pronto prima di avviare QEMU e che il cleanup non termini un helper di un'altra VM.

### HugePages
Preservare calcolo, allocazione, verifica, opzioni QEMU e rilascio. Distinguere memoria richiesta, memoria effettivamente disponibile e risorse preesistenti dell'host; non liberare pagine non allocate dal programma.

## Criteri di accettazione

Test isolati con processi finti e filesystem temporanei; test d'integrazione su host Linux per avvio, riavvio, arresto normale e fallimento intermedio.
