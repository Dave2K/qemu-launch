import re
import os

class BashEmulator:
    """
    Emula un ambiente Bash per valutare le configurazioni.
    Supporta assegnazioni di variabili, espansioni di parametri,
    espansioni aritmetiche e array associativi.
    """
    def __init__(self):
        self.env = {}  # Dizionario per memorizzare le variabili Bash
        self.associative_arrays = {} # Dizionario per memorizzare gli array associativi

    def _glob_to_regex(self, glob_pattern, is_prefix=False, is_suffix=False):
        """
        Converte un pattern glob Bash in un pattern regex Python.
        Gestisce '*' e '?' come caratteri jolly Bash.
        """
        # Escape tutti i caratteri regex speciali tranne '*' e '?'
        regex_pattern = re.escape(glob_pattern)
        # Sostituisci i caratteri jolly glob con i loro equivalenti regex
        regex_pattern = regex_pattern.replace(r'\*', '.*')
        regex_pattern = regex_pattern.replace(r'\?', '.')

        if is_prefix:
            regex_pattern = '^' + regex_pattern
        if is_suffix:
            regex_pattern = regex_pattern + '$'
        return regex_pattern

    def _evaluate_arithmetic(self, expression):
        """
        Valuta un'espressione aritmetica Bash $((...)).
        Supporta solo numeri interi e operatori comuni.
        Gestisce gli operatori di incremento/decremento con effetti collaterali.
        """
        # Sostituisci le variabili nell'espressione con i loro valori interi
        # Questo è un approccio semplificato; un parser AST sarebbe più robusto.
        # Per sicurezza, si limita l'ambiente di eval.
        
        # Gestione pre-incremento/decremento (es. ++x, --x)
        def pre_inc_dec_replacer(match):
            op = match.group(1)
            var_name = match.group(2)
            current_val = int(self.env.get(var_name, 0))
            if op == '++':
                new_val = current_val + 1
            else: # --
                new_val = current_val - 1
            self.env[var_name] = str(new_val)
            return str(new_val)

        expression = re.sub(r'(\+\+|--)([a-zA-Z_][a-zA-Z0-9_]*)', pre_inc_dec_replacer, expression)

        # Sostituisci le variabili rimanenti
        def var_replacer(match):
            var_name = match.group(1)
            return str(int(self.env.get(var_name, 0))) # Assicurati che siano interi

        expression = re.sub(r'\b([a-zA-Z_][a-zA-Z0-9_]*)\b', var_replacer, expression)

        try:
            # Esegui l'espressione in un ambiente controllato
            # Nota: eval() è potente ma deve essere usato con cautela.
            # Qui è limitato a operazioni numeriche e variabili già risolte.
            result = eval(expression, {"__builtins__": None}, {})
            
            # Gestione post-incremento/decremento (es. x++, x--)
            # Questo deve avvenire DOPO la valutazione dell'espressione
            def post_inc_dec_replacer_effect(match):
                op = match.group(2)
                var_name = match.group(1)
                current_val = int(self.env.get(var_name, 0))
                if op == '++':
                    self.env[var_name] = str(current_val + 1)
                else: # --
                    self.env[var_name] = str(current_val - 1)
                # Il valore restituito dall'espressione è quello PRIMA dell'incremento
                return "" # Non influenza il risultato dell'espressione corrente

            re.sub(r'\b([a-zA-Z_][a-zA-Z0-9_]*)(\+\+|--)\b', post_inc_dec_replacer_effect, expression)

            return str(int(result)) # Assicurati che il risultato sia un intero
        except ZeroDivisionError:
            raise ValueError("Errore Bash: divisione per zero nell'espansione aritmetica.") [2]
        except Exception as e:
            raise ValueError(f"Errore nella valutazione aritmetica: {e}") [2]

    def _resolve_expression(self, expr_str):
        """
        Risolve un'espressione Bash che può contenere espansioni di parametri,
        espansioni aritmetiche e manipolazioni di stringhe.
        Processa ricorsivamente le espansioni annidate dall'interno verso l'esterno.
        """
        # Espansione aritmetica: $((...))
        # Deve essere risolta per prima se annidata
        def arithmetic_replacer(match):
            arith_expr = match.group(1)
            return self._evaluate_arithmetic(arith_expr)

        # Loop per risolvere espansioni aritmetiche annidate
        while re.search(r'\$\(\((.*?)\)\)', expr_str):
            expr_str = re.sub(r'\$\(\((.*?)\)\)', arithmetic_replacer, expr_str)

        # Espansione di parametri: ${VAR}, ${VAR:-word}, ${VAR:=word}, ecc.
        # Esempio: ${parameter:offset:length}, ${parameter#pattern}, ${parameter//pattern/string}
        # Regex per catturare vari tipi di espansioni di parametri
        # Questo è un pattern complesso per catturare la maggior parte dei casi
        param_expansion_pattern = re.compile(
            r'\$\{([a-zA-Z_][a-zA-Z0-9_]*)(?::([-+]?\d+)(?::(\d+))?)?(?:([#%])([#%])?(.*?))?(?:([/])([/])?(.*?)(?:/(.*?))?)?\}'
        )

        def param_replacer(match):
            var_name = match.group(1)
            offset = match.group(2)
            length = match.group(3)
            
            # Pattern removal/substitution operators
            op_type = match.group(4) # #, %, /
            op_modifier = match.group(5) # second #, %, /
            pattern = match.group(6) # pattern for removal/substitution
            
            # Substitution specific parts
            sub_op = match.group(7) # /
            sub_modifier = match.group(8) # second /
            sub_pattern = match.group(9) # pattern for substitution
            sub_string = match.group(10) # replacement string

            # Gestione array associativi (es. VM_STORAGE_DEVICES["ovmf_code"])
            if '[' in var_name and ']' in var_name:
                array_name, key_part = var_name.split('[', 1)
                key = key_part.rstrip(']')
                array_val = self.associative_arrays.get(array_name, {})
                return array_val.get(key, '')

            current_value = self.env.get(var_name, '')

            # Gestione ${parameter:-word} e ${parameter:=word}
            if offset and not length and not op_type and not sub_op:
                # Questo è un po' un hack per distinguere :- e := da substring
                # Se l'offset è un numero e non c'è lunghezza o altri operatori,
                # potrebbe essere un default value.
                # La regex sopra è stata pensata per catturare offset/length PRIMA
                # degli operatori di default/assignment.
                # Rivediamo la logica per :- e :=
                
                # La regex principale non cattura direttamente :- e := in modo pulito
                # come operatori separati da offset/length.
                # Dobbiamo gestirli come casi speciali o raffinare la regex.
                # Per ora, useremo una regex più semplice per questi due.
                pass # Verranno gestiti da un'altra passata o regex più specifica
            
            # Substring expansion ${parameter:offset:length}
            if offset is not None:
                try:
                    offset = int(offset)
                    if length is not None:
                        length = int(length)
                        # Bash: offset negativo con spazio per non confondere con :-
                        # Python: slicing gestisce offset negativi
                        if offset < 0:
                            # Bash: offset negativo è dalla fine, ma se c'è length, è da offset a (offset+length)
                            # Esempio: ${PATH:-4} è diverso da ${PATH: -4}
                            # La nostra regex cattura :offset:length, quindi assumiamo sia substring.
                            # Se l'offset è negativo, Bash lo interpreta dalla fine.
                            # Se c'è anche una lunghezza, è dalla posizione calcolata.
                            start_index = len(current_value) + offset
                            end_index = start_index + length
                            return current_value[start_index:end_index][1]
                        else:
                            return current_value[offset:offset+length][1, 3]
                    else:
                        # ${parameter:offset}
                        if offset < 0:
                            return current_value[len(current_value) + offset:][1]
                        else:
                            return current_value[offset:][1, 3]
                except ValueError:
                    # Non è un offset numerico, potrebbe essere un operatore come :- o :=
                    # Questo caso è gestito dalla regex più specifica sotto
                    pass

            # Pattern removal/substitution
            if op_type:
                if op_type == '#': # Prefix removal
                    is_longest = (op_modifier == '#')
                    regex = self._glob_to_regex(pattern, is_prefix=True, is_suffix=False)
                    if is_longest:
                        return re.sub(regex, '', current_value, 1) # Solo la prima occorrenza del pattern più lungo [1, 3]
                    else:
                        return re.sub(regex, '', current_value, 1) # Solo la prima occorrenza del pattern più corto [1, 3]
                elif op_type == '%': # Suffix removal
                    is_longest = (op_modifier == '%')
                    regex = self._glob_to_regex(pattern, is_prefix=False, is_suffix=True)
                    if is_longest:
                        return re.sub(regex, '', current_value, 1) [1, 3]
                    else:
                        return re.sub(regex, '', current_value, 1) [1, 3]
                elif op_type == '/': # Substitution
                    regex = self._glob_to_regex(sub_pattern)
                    if sub_modifier == '/': # Global replacement
                        return re.sub(regex, sub_string, current_value) [3]
                    else: # First match only
                        return re.sub(regex, sub_string, current_value, 1) [3]
            
            # Se non ci sono operatori speciali, è una semplice sostituzione
            return current_value

        # Prima passata per le espansioni semplici ${VAR}
        expr_str = re.sub(r'\$\{([a-zA-Z_][a-zA-Z0-9_]*)\}', lambda m: self.env.get(m.group(1), ''), expr_str)
        expr_str = re.sub(r'\$([a-zA-Z_][a-zA-Z0-9_]*)', lambda m: self.env.get(m.group(1), ''), expr_str)

        # Seconda passata per le espansioni più complesse che modificano lo stato o hanno logica
        # ${parameter:-word}, ${parameter:=word}, ${parameter:?word}, ${parameter:+word}
        # Questa regex è più specifica per questi casi
        complex_param_pattern = re.compile(
            r'\$\{([a-zA-Z_][a-zA-Z0-9_]*)(:[-=?+])(.*?)\}'
        )

        def complex_param_replacer(match):
            var_name = match.group(1)
            operator = match.group(2)
            word = match.group(3)
            
            # Risolvi 'word' ricorsivamente, nel caso contenga altre espansioni
            resolved_word = self._resolve_expression(word)

            current_value = self.env.get(var_name)
            is_unset_or_null = (current_value is None or current_value == '')

            if operator == ':-': # Se unset o null, usa 'word', non modifica
                return resolved_word if is_unset_or_null else current_value [4, 1]
            elif operator == ':=': # Se unset o null, assegna 'word' e usa
                if is_unset_or_null:
                    self.env[var_name] = resolved_word
                    return resolved_word [4, 1]
                return current_value
            elif operator == ':?': # Se unset o null, errore
                if is_unset_or_null:
                    raise ValueError(f"Errore Bash: parametro '{var_name}' non impostato o nullo: {resolved_word}") [1]
                return current_value
            elif operator == ':+': # Se impostato e non null, usa 'word', altrimenti nulla
                return resolved_word if not is_unset_or_null else '' [1]
            return current_value

        # Loop per risolvere espansioni complesse annidate
        while re.search(complex_param_pattern, expr_str):
            expr_str = re.sub(complex_param_pattern, complex_param_replacer, expr_str)

        # Ultima passata per le espansioni di substring e pattern removal/substitution
        # che non sono state catturate dalle regex precedenti o che potrebbero essere annidate
        # all'interno di stringhe già parzialmente risolte.
        # Questo è il punto in cui la regex 'param_expansion_pattern' definita sopra
        # dovrebbe essere applicata per catturare i casi di substring, #, %, /
        
        # Per semplicità e per evitare un parser troppo complesso,
        # applichiamo la regex principale per substring/pattern removal/substitution
        # dopo aver risolto le espansioni di default/assignment.
        # In un parser Bash completo, l'ordine di valutazione è cruciale e ricorsivo.
        
        # Applica la regex per substring e pattern removal/substitution
        # Questa passata deve essere fatta dopo che le variabili sono state risolte
        # e prima che la stringa finale venga restituita.
        # La funzione `param_replacer` gestisce già la logica.
        expr_str = re.sub(param_expansion_pattern, param_replacer, expr_str)

        return expr_str

    def parse_line(self, line):
        """
        Parsa una singola riga del file Bash e aggiorna l'ambiente.
        """
        line = line.strip()
        if not line or line.startswith('#'):
            return

        # Gestione del comando 'source'
        source_match = re.match(r'^(source|\.)\s+([^\s]+)', line)
        if source_match:
            file_to_source = source_match.group(2)
            # Risolvi il percorso relativo al file corrente se necessario
            # Per questo esempio, assumiamo che i file siano nella stessa directory
            self.load_config(file_to_source)
            return

        # Gestione di 'declare -A' per array associativi [5, 6]
        declare_array_match = re.match(r'^declare\s+-A\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*\((.*)\)', line)
        if declare_array_match:
            array_name = declare_array_match.group(1)
            content = declare_array_match.group(2)
            
            array_data = {}
            # Parsa il contenuto dell'array (es. [key]="value" [key2]="value2")
            # Questo è un parsing semplificato e potrebbe non gestire tutti i casi complessi
            # come valori con spazi non quotati o espansioni annidate all'interno delle chiavi/valori.
            pairs = re.findall(r'\[\s*["\']?(.*?)\s*["\']?\]\s*=\s*["\']?(.*?)\s*["\']?', content)
            for key, value in pairs:
                # Risolvi le espansioni all'interno della chiave e del valore
                resolved_key = self._resolve_expression(key)
                resolved_value = self._resolve_expression(value)
                array_data[resolved_key] = resolved_value
            self.associative_arrays[array_name] = array_data
            return

        # Gestione delle assegnazioni di variabili (VAR=value) [1, 3]
        # Assicurati che non ci siano spazi attorno all'uguale [3]
        assignment_match = re.match(r'^([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(.*)', line)
        if assignment_match:
            var_name = assignment_match.group(1)
            value_str = assignment_match.group(2)
            
            # Risolvi le espansioni all'interno del valore assegnato
            resolved_value = self._resolve_expression(value_str)
            self.env[var_name] = resolved_value
            return
        
        # Gestione di 'declare -r' per variabili readonly [3, 6]
        declare_read_only_match = re.match(r'^declare\s+-r\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(.*)', line)
        if declare_read_only_match:
            var_name = declare_read_only_match.group(1)
            value_str = declare_read_only_match.group(2)
            resolved_value = self._resolve_expression(value_str)
            # In un emulatore completo, si dovrebbe marcare la variabile come readonly
            # e impedire modifiche successive. Per questo script, la trattiamo come una normale assegnazione.
            self.env[var_name] = resolved_value
            return

        # Gestione di 'declare -i' per variabili intere [2]
        declare_int_match = re.match(r'^declare\s+-i\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(.*)', line)
        if declare_int_match:
            var_name = declare_int_match.group(1)
            value_str = declare_int_match.group(2)
            resolved_value = self._evaluate_arithmetic(value_str) # Valuta come espressione aritmetica
            self.env[var_name] = resolved_value
            return

        # Gestione di espansioni di parametri che non sono assegnazioni dirette
        # es. : ${USER_ID:?User ID missing}
        # Queste vengono gestite da _resolve_expression, ma se sono su una riga a sé stante
        # e non sono assegnazioni, devono essere comunque processate per i loro effetti collaterali (es. errore)
        if re.match(r'^\s*\$\{[a-zA-Z_][a-zA-Z0-9_]*:[-=?+].*?\}\s*$', line):
            try:
                self._resolve_expression(line)
            except ValueError as e:
                print(f"Errore durante l'elaborazione della riga: {line} -> {e}")
        
        # Gestione di $((...)) su una riga a sé stante (es. per effetti collaterali di ++/--)
        if re.match(r'^\s*\$\(\(.*\)\)\s*$', line):
            try:
                self._evaluate_arithmetic(line.strip().strip('$()'))
            except ValueError as e:
                print(f"Errore durante l'elaborazione della riga aritmetica: {line} -> {e}")


    def load_config(self, file_path):
        """
        Carica e processa un file di configurazione Bash.
        """
        try:
            with open(file_path, 'r') as f:
                for line in f:
                    self.parse_line(line)
        except FileNotFoundError:
            print(f"Errore: File di configurazione '{file_path}' non trovato.")
        except ValueError as e:
            print(f"Errore di configurazione in '{file_path}': {e}")

    def get_final_config(self):
        """
        Restituisce la configurazione finale dell'ambiente.
        """
        # Unisci gli array associativi nell'ambiente principale per una visualizzazione più semplice
        # o mantienili separati a seconda del formato di output desiderato.
        # Per questo esempio, li manteniamo separati ma li stampiamo.
        return self.env, self.associative_arrays

def print_vm_config(vm_config_file, fallback_config_file):
    """
    Funzione principale per stampare la configurazione finale della VM.
    """
    emulator = BashEmulator()

    # Carica prima il file di fallback per i valori predefiniti
    emulator.load_config(fallback_config_file)
    # Poi carica il file principale, che sovrascriverà i valori di fallback
    emulator.load_config(vm_config_file)

    final_env, final_arrays = emulator.get_final_config()

    print("Configurazione finale della VM:")
    print("--------------------------------")
    # Ordina le chiavi per una stampa consistente
    for key in sorted(final_env.keys()):
        print(f"{key}=\"{final_env[key]}\"")
    
    if final_arrays:
        print("\nArray Associativi:")
        print("--------------------")
        for array_name in sorted(final_arrays.keys()):
            array_data = final_arrays[array_name]
            print(f"declare -A {array_name}=(")
            for key in sorted(array_data.keys()):
                print(f"    [\"{key}\"]=\"{array_data[key]}\"")
            print(")")

# Esempio di utilizzo:
if __name__ == "__main__":
    # Definisci i nomi dei file di configurazione Bash
    # Assicurati che questi percorsi siano corretti rispetto alla posizione dello script Python
    VM_CONFIG_FILE = "../vm_config_windows.sh"
    FALLBACK_CONFIG_FILE = "../modules/fallback_config.sh"

    # Esegui la funzione principale per stampare la configurazione
    print_vm_config(VM_CONFIG_FILE, FALLBACK_CONFIG_FILE)