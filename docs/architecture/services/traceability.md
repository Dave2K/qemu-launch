# Tracciabilità — Servizi

> Baseline da verificare.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| SVC-001 | `modules/swtpm.sh` | binario, stato, socket, permessi, PID, cleanup | `services/tpm/` | avvio, stato persistente, stop e crash | UNVERIFIED |
| SVC-002 | `modules/virtiofs.sh` | virtiofsd, path, tag, socket, permessi | `services/virtiofs/` | readiness, accesso guest e cleanup | UNVERIFIED |
| SVC-003 | `modules/hugepages.sh` | calcolo, allocazione, mount, rollback | `services/hugepages/` | host controllato e risorse preesistenti | UNVERIFIED |

## Traccia risorsa per ogni servizio

Per ogni servizio annotare: prerequisiti, configurazione, comando esatto e versione binario, file/socket creati, processo proprietario, criterio di readiness, timeout, dipendenza da QEMU, segnali, cleanup normale e cleanup in caso di fallimento parziale.

Non terminare processi o rimuovere socket basandosi soltanto su un PID/percorso: verificare la proprietà della risorsa e l'identità della sessione.
