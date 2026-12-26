# Audit script-test

Sorgente: `script-test/`.

## Classificazione richiesta

Ogni file va classificato come:
- diagnostica host;
- test manuale ripetibile;
- esperimento/prototipo;
- utility di analisi configurazione;
- esempio di avvio QEMU/servizi;
- procedura che modifica il sistema.

## Attività

- [ ] Leggere ogni script senza eseguirlo.
- [ ] Identificare input, output, dipendenze e privilegi.
- [ ] Registrare file/processi/socket creati.
- [ ] Individuare sovrapposizioni con il prodotto.
- [ ] Decidere se mantenerlo come tool, convertirlo in test automatico o archiviarlo.
- [ ] Non promuovere automaticamente gli script diagnostici a test di regressione.
