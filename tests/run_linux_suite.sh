#!/usr/bin/env bash
# Suite unica Linux/Kubuntu. Non avvia né arresta VM reali.
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

printf '%s\n' "=== PREREQUISITI ==="
for command_name in bash python3; do
    command -v "$command_name" >/dev/null 2>&1 || fail "comando richiesto non disponibile: $command_name"
done
printf '%s\n' "PASS: Bash e Python 3 disponibili"

printf '\n%s\n' "=== SINTASSI BASH ==="
bash_files=()
while IFS= read -r -d '' file; do
    bash_files+=("$file")
done < <(find . -type f -name '*.sh' -not -path './.git/*' -print0)
(("${#bash_files[@]}" > 0)) || fail "nessuno script Bash trovato"
for file in "${bash_files[@]}"; do
    bash -n "$file" || fail "sintassi Bash: $file"
done
printf 'PASS: %d script Bash\n' "${#bash_files[@]}"

printf '\n%s\n' "=== COMPILAZIONE PYTHON ==="
python_files=()
while IFS= read -r -d '' file; do
    python_files+=("$file")
done < <(git ls-files -z -- '*.py')
if (("${#python_files[@]}" > 0)); then
    pycache_dir="$(mktemp -d)"
    trap 'rm -rf "$pycache_dir"' EXIT
    PYTHONPYCACHEPREFIX="$pycache_dir" python3 -m py_compile "${python_files[@]}" || fail "compilazione Python"
    printf 'PASS: %d file Python\n' "${#python_files[@]}"
else
    printf '%s\n' "SKIP: nessun file Python"
fi

printf '\n%s\n' "=== TEST BASH ==="
shell_tests=()
while IFS= read -r -d '' file; do
    shell_tests+=("$file")
done < <(find . -type f -name 'test_*.sh' -not -path './.git/*' -print0 | sort -z)
(("${#shell_tests[@]}" > 0)) || fail "nessun test Bash trovato"
for test_file in "${shell_tests[@]}"; do
    printf '\n--- %s ---\n' "$test_file"
    bash "$test_file" || fail "$test_file"
done
printf '\nPASS: %d test Bash\n' "${#shell_tests[@]}"

printf '\n%s\n' "=== TEST UNITARI PYTHON ==="
if find . -type f -path '*/tests/test_*.py' -not -path './.git/*' -print -quit | grep -q .; then
    python3 -m unittest discover -s tests -p 'test_*.py' -v || fail "test unitari Python"
    printf '%s\n' "PASS: test unitari Python"
else
    printf '%s\n' "SKIP: nessun test Python in tests/"
fi

printf '\n%s\n' "=== VERIFICA DIFF ==="
git diff --check || fail "git diff --check"
printf '%s\n' "PASS: nessun errore whitespace nel diff locale"

printf '\n%s\n' "=== RISULTATO FINALE ==="
printf 'PASS: suite Linux completata (%d script Bash, %d test Bash, %d file Python compilati)\n' \
    "${#bash_files[@]}" "${#shell_tests[@]}" "${#python_files[@]}"
