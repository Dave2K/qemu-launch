#!/usr/bin/env python3
"""
print_vm_config.py
 - Risolve placeholder anche annidati e `${VAR:=default}` con assegnazione
"""

import argparse
import re
from pathlib import Path
import pprint

DEFAULT_CONFIG_PATH = Path('../vm_config_windows.sh')
DEFAULT_FALLBACK_PATH = Path('../modules/fallback_config.sh')

# RegEx
VAR_NAME_REGEX = re.compile(r'^[A-Z][A-Z0-9_]+$')

placeholder_patterns = {
    'default': re.compile(r"\${([A-Z0-9_]+):[-=]([^}]+)}"),
    'replace': re.compile(r"\${([A-Z0-9_]+)//([^/]+)/([^}]+)}"),
    'var': re.compile(r"\${([A-Z0-9_]+)}"),
}

def parse_and_resolve_config(path):
    raw = {}

    # Lettura raw variabili
    for line in Path(path).read_text().splitlines():
        content = line.split('#', 1)[0].strip()
        if '=' not in content:
            continue
        key, val = content.split('=', 1)
        key = key.strip()
        val = val.strip().strip('"').strip("'")
        if VAR_NAME_REGEX.match(key):
            raw[key] = val

    def resolve(val, depth=0):
        if not isinstance(val, str) or depth > 10:
            return val
        orig = val

        # ${VAR:=default} e ${VAR:-default}
        def repl_default(m):
            var, default = m.group(1), resolve(m.group(2), depth + 1)
            if m.group(0)[3] == '=':  # :=
                if var not in raw or not raw[var]:
                    raw[var] = default
            return raw.get(var, default)

        val = placeholder_patterns['default'].sub(repl_default, val)

        # ${VAR//a/b}
        def repl_replace(m):
            var, pat, repl = m.group(1), m.group(2), m.group(3)
            return raw.get(var, '').replace(pat, repl)

        val = placeholder_patterns['replace'].sub(repl_replace, val)

        # ${VAR}
        def repl_var(m):
            return raw.get(m.group(1), m.group(0))

        val = placeholder_patterns['var'].sub(repl_var, val)

        return resolve(val, depth + 1) if val != orig else val

    return {k: resolve(v) for k, v in raw.items()}


def parse_and_resolve_fallback(path, context):
    raw = {}
    for line in Path(path).read_text().splitlines():
        content = line.split('#', 1)[0].strip()
        if '=' not in content:
            continue
        key, val = content.split('=', 1)
        key = key.strip()
        val = val.strip().strip('"').strip("'")
        if VAR_NAME_REGEX.match(key):
            raw[key] = val

    def resolve(val, depth=0):
        if not isinstance(val, str) or depth > 10:
            return val
        orig = val

        def repl_default(m):
            var, default = m.group(1), resolve(m.group(2), depth + 1)
            if m.group(0)[3] == '=' and (var not in context or not context[var]):
                context[var] = default
            return context.get(var, default)

        val = placeholder_patterns['default'].sub(repl_default, val)

        def repl_replace(m):
            var, pat, repl = m.group(1), m.group(2), m.group(3)
            return context.get(var, raw.get(var, '')).replace(pat, repl)

        val = placeholder_patterns['replace'].sub(repl_replace, val)

        def repl_var(m):
            var = m.group(1)
            return context.get(var, raw.get(var, m.group(0)))

        val = placeholder_patterns['var'].sub(repl_var, val)

        return resolve(val, depth + 1) if val != orig else val

    return {k: resolve(v) for k, v in raw.items()}


def main():
    parser = argparse.ArgumentParser(description='Stampa config e fallback QEMU')
    parser.add_argument('-c', '--config', type=Path, help='File principale (.sh)')
    parser.add_argument('-f', '--fallback', type=Path, default=DEFAULT_FALLBACK_PATH, help='File di fallback (.sh)')
    args = parser.parse_args()

    cfg_path = args.config or DEFAULT_CONFIG_PATH
    fb_path = args.fallback

    if not cfg_path.exists():
        print(f"Errore: '{cfg_path}' non trovato.")
        return
    if not fb_path.exists():
        print(f"Errore: '{fb_path}' non trovato.")
        return

    cfg = parse_and_resolve_config(cfg_path)
    fb = parse_and_resolve_fallback(fb_path, cfg)

    print('Configurazione principale (CONFIG):')
    pprint.pprint(cfg)
    print('\nConfigurazione di fallback (FALLBACK):')
    pprint.pprint(fb)


if __name__ == '__main__':
    main()
