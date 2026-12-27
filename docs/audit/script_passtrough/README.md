# Audit procedure passthrough

Sorgente: `script_passtrough/` (nome originale della directory).

<badge>Audit di sicurezza obbligatorio</badge>

## Attività read-only iniziali

- [ ] Leggere gli script e identificare tutti i comandi eseguiti.
- [ ] Elencare file host letti e modificati.
- [ ] Identificare GRUB, initramfs, moduli kernel, driver binding e configurazioni persistenti.
- [ ] Identificare backup, rollback e condizioni di recovery.
- [ ] Distinguere rilevamento hardware da modifica dello stato host.
- [ ] Documentare i prerequisiti IOMMU/VFIO.

## Divieti durante la ricognizione

- Non eseguire gli script sull'host di lavoro.
- Non provare comandi sudo o modifiche a GRUB/initramfs.
- Non caricare/scaricare moduli o effettuare bind/unbind di dispositivi.
- Non classificare le procedure come sicure finché non è stata completata una review.

## Output

Scheda per ogni script, matrice dei privilegi, elenco side effect e procedura di rollback verificata su host dedicato. L'integrazione nel futuro prodotto richiede decisione separata.
