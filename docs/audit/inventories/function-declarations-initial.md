# Prima scansione delle dichiarazioni di funzione

> Ricognizione statica iniziale dei file letti alla baseline `cbf56b4500bb0f80a26ccb7ebfc0393533d1f37c`.  
> Non è un inventario completo: alcune dichiarazioni possono usare sintassi diversa; non sono ancora mappati chiamanti, variabili o effetti.

| File | Funzioni rilevate (riga: nome) |
|---|---|
| `launch.sh` | 20 `die`; 102 `run_timed_step` |
| `modules/audio.sh` | 3 `build_qemu_audio_args` |
| `modules/cpu-pinning.sh` | Nessuna rilevata dalla scansione; verificare manualmente |
| `modules/error_handling.sh` | 8 `script_handle_unexpected_error`; 30 `script_handle_exit`; 65 `script_install_error_handling` |
| `modules/fallback_config.sh` | Nessuna rilevata dalla scansione; verificare manualmente |
| `modules/graphic.sh` | 3 `build_qemu_graphic_args` |
| `modules/host_info.sh` | 6 `detect_host_info`; 81 `is_cpu_virtualization_supported`; 85 `is_iommu_enabled`; 89 `is_iommu_groups_present`; 93 `is_kvm_loaded`; 97 `is_vfio_loaded`; 101 `get_os_name`; 105 `get_os_version`; 109 `get_os_family`; 113 `get_os_codename`; 117 `is_os_supported` |
| `modules/hugepages.sh` | 3 `setup_hugepages`; 62 `cleanup_hugepages`; 88 `build_qemu_hugepages_args` |
| `modules/input.sh` | 3 `build_qemu_input_args` |
| `modules/logging.sh` | 6 `init_logging`; 16 `cleanup_logging`; 24 `_log`; 58 `log_operation`; 59 `log_trace`; 60 `log_debug`; 61 `log_info`; 62 `log_warn`; 63 `log_error`; 64 `log_success` |
| `modules/misc.sh` | 5 `check_environment`; 153 `fix_environment_perms`; 173 `fix_permissions`; 302 `device_file_exists`; 308 `device_file_writable`; 314 `cleanup_all`; 365 `convert_to_kb`; 389 `kb_to_mb`; 395 `kb_to_gb`; 401 `get_total_vcpus`; 409 `show_host_info`; 431 `show_vm_info`; 481 `format_args`; 495 `log_array_vm` |
| `modules/qemu_arguments.sh` | 4 `add_qemu_args_by_builder`; 14 `prepare_qemu_arguments`; 100 `build_qemu_device_args` |
| `modules/sw_support.sh` | 4 `check_bin`; 28 `check_packages`; 63 `verify_sudo_privileges`; 72 `load_kernel_modules`; 92 `verify_kernel_modules`; 127 `verify_spice_client`; 179 `verify_dependencies` |
| `modules/swtpm.sh` | 4 `setup_swtpm`; 10 `check_tpm_deps`; 56 `cleanup_swtpm`; 79 `build_qemu_swtpm_args` |
| `modules/utils.sh` | 2 `fix_kvm_perms`; 49 `kb_to_mb`; 55 `kb_to_gb`; 61 `get_total_vcpus`; 69 `device_file_exists`; 75 `device_file_writable` |
| `modules/virtiofs.sh` | 7 `cleanup_virtiofsd`; 51 `setup_virtiofsd`; 104 `build_qemu_share_args` |
| `modules/vm_config.sh` | 5 `array_contains`; 16 `device_type_is_supported`; 21 `device_profile_is_supported`; 27 `set_vm_config`; 34 `get_vm_config`; 40 `build_config_keycs`; 47 `build_config_param_key`; 53 `get_config_param`; 68 `set_config_param`; 76 `build_config_type_key`; 82 `get_config_type`; 87 `set_config_type`; 94 `build_config_profile_key`; 100 `get_config_profile`; 105 `set_config_profile`; 112 `get_config_count`; 124 `add_config`; 137 `register_params_from_profile`; 158 `parse_and_register_config`; 278 `build_vmconfig` |
| `modules/vm_device.sh` | 5 `load_device_modules`; 16 `set_vm_device`; 23 `get_vm_device`; 29 `build_device_keycs`; 37 `build_device_param_key`; 43 `get_device_param`; 58 `set_device_param`; 66 `build_device_id_key`; 72 `get_device_id`; 77 `set_device_id`; 84 `build_device_type_key`; 90 `get_device_type`; 95 `set_device_type`; 102 `build_device_profile_key`; 108 `get_device_profile`; 113 `set_device_profile`; 120 `get_device_count`; 132 `get_device_count_by_type`; 150 `generate_device_id`; 159 `generate_controller_id`; 166 `generate_iothread_id`; 172 `generate_namespace_id`; 178 `generate_usb_id`; 185 `add_device`; 206 `build_vmdevices`; 285 `find_devices_by_params`; 334 `get_qemu_params`; 349 `transfer_params_from_config_to_device` |
| `modules/device/drive.sh` | 4 `drive_attach_device`; 23 `qemu_drive_attach_device` |
| `modules/device/network.sh` | 3 `generate_mac_address`; 9 `network_attach_device`; 28 `qemu_network_attach_device` |
| `modules/device/nvme.sh` | 15 `generate_controller_nvme_id`; 28 `nvme_allocate_namespace_id`; 52 `generate_nvme_serial`; 59 `nvme_attach_device`; 106 `qemu_nvme_attach_device` |
| `modules/device/sata.sh` | 14 `generate_controller_sata_id`; 26 `sata_attach_device`; 103 `qemu_sata_attach_device` |
| `modules/device/scsi.sh` | 11 `generate_controller_scsi_id`; 21 `scsi_attach_device`; 80 `qemu_scsi_attach_device` |
| `modules/device/usb.sh` | 10 `generate_controller_usb_id`; 19 `usb_attach_device`; 53 `qemu_usb_attach_device` |
| `modules/device/virtioblk.sh` | 11 `generate_controller_virtioblkblk_id`; 21 `virtioblk_attach_device`; 79 `qemu_virtioblk_attach_device` |
| `tools.sh` | 56 `main_menu`; 82 `menu_usb`; 141 `handle_usb_select`; 161 `fix_usb_device_permissions`; 185 `usb_hotplug_with_retry`; 272 `guest_shutdown`; 296 `terminate_qemu`; 325 `info_qemu_menu`; 457 `riprendi_finestra_qemu` |
| `tools_utils.sh` | 6 `check_qemu_pid`; 31 `verify_usb_permissions`; 120 `qemu_monitor_cmd`; 149 `print_qemu_parameters`; 172 `get_qemu_uptime`; 184 `get_qemu_cpu_info`; 190 `get_qemu_memory_info`; 202 `get_qemu_storage_info`; 213 `get_qemu_network_info`; 224 `get_qemu_av_info`; 234 `get_qemu_monitor_spice_tpm_info`; 245 `print_qemu_info` |
| `script-test/system-info.sh` | 4 `get_battery`; 9 `get_ip`; 13 `get_resolution`; 17 `get_package_count`; 25 `get_shell_version` |
| `script-test/tools.sh` | 30 `verify_connection`; 57 `get_host_usb_array`; 72 `get_guest_usb_array`; 86 `list_usb_devices`; 100 `usb_management`; 142 `main_menu` |
| `script-test/vm-virtiofsd-boot.sh` | 19 `cleanup`; 32 `fix_permissions`; 41 `start_virtiofsd`; 88 `start_qemu` |
| `script-test/vm-virtiofsd-win.sh` | 22 `cleanup`; 35 `fix_permissions`; 47 `start_virtiofsd`; 93 `start_qemu` |

## Da verificare manualmente

La scansione usa una regex sulle dichiarazioni più comuni `name() {` e `function name() {`. Le righe indicate sono punti di partenza. Cercare anche funzioni in una sola riga, definizioni dinamiche, alias, callback e funzioni generate da `eval`. Verificare i file in cui la scansione non ha rilevato funzioni.
