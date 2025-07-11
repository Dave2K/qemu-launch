### Ordine di esecuzione 

# Configurazione iniziale
sudo ./imposta-passthrough.sh
sudo reboot

# Verifica configurazione
./controlla-passthrough.sh

# Avvio VM con passthrough
sudo ./start-vm.sh
# Connessione alla VM
remote-viewer spice://localhost:5902

# Ripristino completo (quando non serve più)
sudo ./reimposta-normale.sh
sudo reboot

enable-gpu-passthrough.sh
disable-gpu-passthrough.sh

