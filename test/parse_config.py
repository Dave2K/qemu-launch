import os
import re
import sys
from collections import OrderedDict

def parse_config_file(file_path, config):
    """Analizza un file di configurazione Bash e aggiorna il dizionario config"""
    try:
        with open(file_path, 'r') as f:
            content = f.read()
    except FileNotFoundError:
        print(f"Errore: File non trovato - {file_path}", file=sys.stderr)
        sys.exit(1)
    
    # Elabora le linee del file
    for line in content.splitlines():
        line = line.strip()
        
        # Salta commenti e linee vuote
        if not line or line.startswith('#') or line.startswith('#!/'):
            continue
        
        # Gestione variabili semplici
        if match := re.match(r'^(\w+)=(".*?"|\'.*?\'|.*?)(?:#|$)', line):
            var_name, var_value = match.groups()
            var_value = var_value.strip('\'"')
            
            # Gestione valori con sostituzioni ${VAR:=default}
            if '${' in var_value:
                var_value = expand_default_values(var_value, config)
            
            config[var_name] = var_value
        
        # Gestione array associativi
        elif match := re.match(r'^declare -A (\w+)=\((.*)\)', line):
            array_name = match.group(1)
            array_content = match.group(2)
            
            # Analizza il contenuto dell'array
            config[array_name] = parse_associative_array(array_content, config)
    
    return config

def expand_default_values(value, config):
    """Gestisce le sostituzioni ${VAR:=default}"""
    def replace_default(match):
        var_name = match.group(1)
        default_value = match.group(2)
        return config.get(var_name, default_value)
    
    return re.sub(r'\$\{(\w+):=([^}]*)\}', replace_default, value)

def parse_associative_array(content, config):
    """Analizza una dichiarazione di array associativo Bash"""
    array = OrderedDict()
    items = re.findall(r'\["([^"]+)"\]="([^"]*)"', content)
    
    for key, value in items:
        # Espande le variabili nel valore
        expanded_value = value
        for var_name, var_value in config.items():
            expanded_value = expanded_value.replace(f'${{{var_name}}}', var_value)
            expanded_value = expanded_value.replace(f'${var_name}', var_value)
        array[key] = expanded_value
    
    return array

def resolve_variable_references(config):
    """Risolvi tutte le referenze a variabili nella configurazione"""
    for key, value in config.items():
        if isinstance(value, dict):
            for subkey, subvalue in value.items():
                value[subkey] = resolve_refs_in_string(subvalue, config)
            config[key] = value
        elif isinstance(value, str):
            config[key] = resolve_refs_in_string(value, config)

def resolve_refs_in_string(s, config):
    """Sostituisce tutte le variabili in una stringa"""
    for var_name, var_value in config.items():
        if not isinstance(var_value, str):
            continue
        s = s.replace(f'${{{var_name}}}', var_value)
        s = s.replace(f'${var_name}', var_value)
    return s

def compute_derived_values(config):
    """Calcola i valori derivati come farebbe Bash"""
    # Sostituzione di stringhe
    config['VM_NAME_SANITIZED'] = config.get('VM_NAME', '').replace(' ', '_')
    
    # Calcoli basati su altre variabili
    config['LOG_FILE'] = f"{config.get('LOG_PATH', '')}/{config['VM_NAME_SANITIZED']}.log"
    config['SMP'] = f"{config.get('VM_SMP_CORES', '')},threads={config.get('VM_SMP_THREADS', '')},sockets={config.get('VM_SMP_SOCKETS', '')}"
    
    # Percorsi calcolati
    temp_dir = config.get('TEMP_PATH', '/tmp')
    log_dir = config.get('LOG_PATH', '')
    config['QEMU_PID_PATHFILE'] = f"{temp_dir}/{config['VM_NAME_SANITIZED']}_qemu.pid"
    config['QEMU_MONITOR_SOCKET_PATHFILE'] = f"{temp_dir}/{config['VM_NAME_SANITIZED']}_monitor.sock"
    config['QEMU_QMP_SOCKET_PATHFILE'] = f"{temp_dir}/{config['VM_NAME_SANITIZED']}_qmp.sock"
    config['VIRTIOFSD_SOCKET_PATHFILE'] = f"{temp_dir}/{config['VM_NAME_SANITIZED']}_virtiofsd.sock"
    config['VIRTIOFSD_LOG_PATHFILE'] = f"{log_dir}/{config['VM_NAME_SANITIZED']}_virtiofsd.log"

def main():
    # Percorsi dei file di configurazione
    current_dir = os.path.dirname(os.path.abspath(__file__))
    fallback_config = os.path.join(current_dir, "../modules", "fallback_config.sh")
    vm_config = os.path.join(current_dir, "../vm_config_windows.sh")
    
    # Carica la configurazione
    config = OrderedDict()
    config = parse_config_file(fallback_config, config)
    config = parse_config_file(vm_config, config)
    
    # Risolvi le dipendenze tra variabili
    resolve_variable_references(config)
    
    # Calcola valori derivati
    compute_derived_values(config)
    
    # Stampa la configurazione finale
    print("=" * 80)
    print(f"{'PARAMETRO':<30} {'VALORE FINALE':<50}")
    print("=" * 80)
    
    for key, value in config.items():
        if isinstance(value, dict):
            print(f"\n{key}:")
            for subkey, subvalue in value.items():
                print(f"  {subkey}: {subvalue}")
        else:
            print(f"{key:<30} {value}")

if __name__ == "__main__":
    main()