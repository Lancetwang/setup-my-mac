#!/usr/bin/env bash
set -euo pipefail

skill_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$skill_root"

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf '%s\n' 'setup-my-mac tests currently require macOS.' >&2
  exit 2
fi

printf '%s\n' 'Checking shell syntax...'
bash -n scripts/preflight.sh
bash -n scripts/discover_clash_proxy.sh
bash -n scripts/verify.sh

printf '%s\n' 'Checking Python syntax...'
python3 - <<'PY'
import ast
from pathlib import Path

for path in Path("scripts").glob("*.py"):
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
    print("AST OK", path)
PY

printf '%s\n' 'Checking skill metadata...'
validator=""
if [[ -n "${CODEX_HOME:-}" ]]; then
  skill_home="$CODEX_HOME"
else
  skill_home="$HOME/.codex"
fi
if [[ -f "$skill_home/skills/.system/skill-creator/scripts/quick_validate.py" ]]; then
  validator="$skill_home/skills/.system/skill-creator/scripts/quick_validate.py"
fi
if [[ -n "$validator" ]]; then
  if python3 -c 'import yaml' >/dev/null 2>&1; then
    python3 "$validator" "$skill_root"
  elif command -v uv >/dev/null 2>&1; then
    uv run --no-project --isolated --with pyyaml python "$validator" "$skill_root"
  else
    printf '%s\n' 'WARN PyYAML/uv unavailable; frontmatter is checked by the Python syntax tests only.'
  fi
else
  printf '%s\n' 'WARN skill-creator validator unavailable; frontmatter is checked by the Python syntax tests only.'
fi

printf '%s\n' 'Checking command interfaces...'
python3 scripts/probe_pypi.py --help >/dev/null
python3 scripts/configure_user.py --help >/dev/null
scripts/discover_clash_proxy.sh --help >/dev/null
scripts/verify.sh --help >/dev/null

test_root="$(mktemp -d "${TMPDIR:-/tmp}/setup-my-mac-test.XXXXXX")"
trap 'rm -rf "$test_root"' EXIT

printf '%s\n' 'Checking isolated apply and idempotence...'
python3 scripts/configure_user.py \
  --root "$test_root" \
  --proxy-url http://127.0.0.1:7897 \
  --pypi-url https://repo.huaweicloud.com/repository/pypi/simple \
  --apply >/dev/null
python3 scripts/configure_user.py \
  --root "$test_root" \
  --proxy-url http://127.0.0.1:7897 \
  --pypi-url https://repo.huaweicloud.com/repository/pypi/simple \
  --apply >"$test_root/second-run.txt"
grep -Fq 'UNCHANGED' "$test_root/second-run.txt"
scripts/verify.sh --root "$test_root" >/dev/null
test "$(stat -f '%Lp' "$test_root/.codex/.env")" = 600
grep -Fq 'font-size = 16' "$test_root/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
grep -Fq 'default = true' "$test_root/.config/uv/uv.toml"

printf '%s\n' 'All offline/isolated tests passed.'
printf '%s\n' 'For end-to-end testing, run preflight and verify --network after Clash has imported a real subscription.'
