# Tracciabilità — Host Linux

> Baseline da verificare. Le procedure che modificano l'host richiedono audit di sicurezza separato.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| HOST-001 | `modules/host_info.sh` | OS, kernel, CPU, KVM, hardware | `host/detection.py` | fixture + host supportato | UNVERIFIED |
| HOST-002 | `modules/sw_support.sh`, `modules/misc.sh` | dipendenze, moduli e binari | `host/dependencies.py` | dipendenze presenti/assenti | UNVERIFIED |
| HOST-003 | `launch.sh`, `modules/misc.sh` | sudo, gruppi e privilegi richiesti | `host/privileges.py` | utente non privilegiato | UNVERIFIED |
| HOST-004 | moduli device e script USB | permessi device e regole | `host/permissions.py` | permessi controllati | UNVERIFIED |
| HOST-006 | `script_passtrough/*.sh` | IOMMU/VFIO, file modificati e rollback | `host/passthrough/` | VM/host dedicato | UNVERIFIED |

## Audit obbligatorio passthrough

Per ciascuno script registrare file host letti/scritti, backup, comandi privilegiati, moduli kernel, GRUB/initramfs, binding/unbinding driver, effetti al reboot, rollback e procedura di recovery. Non migrare queste procedure nel flusso ordinario prima della revisione.
