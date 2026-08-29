#!/usr/bin/env bash
set -uo pipefail

root="${HOME:?HOME is required}"
network=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)
      [[ $# -ge 2 ]] || { printf '%s\n' '--root requires a value' >&2; exit 2; }
      root="$2"
      shift 2
      ;;
    --network)
      network=true
      shift
      ;;
    -h|--help)
      printf '%s\n' 'Usage: verify.sh [--root HOME] [--network]'
      exit 0
      ;;
    *)
      printf 'unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

failures=0
ok() { printf 'OK   %s\n' "$1"; }
warn() { printf 'WARN %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; failures=$((failures + 1)); }

printf '%s\n' 'setup-my-mac verification'
printf '%s\n' '------------------------'

if grep -Fq '# >>> setup-my-mac: proxy >>>' "$root/.zshrc" 2>/dev/null; then
  ok 'terminal proxy managed block'
else
  fail 'terminal proxy managed block missing'
fi

codex_env="$root/.codex/.env"
if [[ -f "$codex_env" ]] && grep -Fq '# >>> setup-my-mac: codex-proxy >>>' "$codex_env"; then
  permissions="$(stat -f '%Lp' "$codex_env" 2>/dev/null || printf '%s' unknown)"
  if [[ "$permissions" == "600" ]]; then
    ok 'Codex proxy file exists with mode 600'
  else
    fail "Codex proxy file mode is $permissions, expected 600"
  fi
else
  fail 'Codex proxy managed file missing'
fi

ghostty_config="$root/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
if [[ -f "$ghostty_config" ]] && grep -Fq '# >>> setup-my-mac: ghostty >>>' "$ghostty_config"; then
  ok 'Ghostty managed block'
else
  warn 'Ghostty config not managed yet'
fi

if [[ -f "$root/.config/pip/pip.conf" ]] && grep -Fq '# >>> setup-my-mac: pip >>>' "$root/.config/pip/pip.conf"; then
  ok 'pip user configuration'
else
  warn 'pip user configuration not managed yet'
fi

if [[ -f "$root/.config/uv/uv.toml" ]] && grep -Fq '# >>> setup-my-mac: uv >>>' "$root/.config/uv/uv.toml"; then
  ok 'uv user configuration'
else
  warn 'uv user configuration not managed yet'
fi

if command -v git >/dev/null 2>&1; then
  if [[ -n "$(git config --global user.name 2>/dev/null)" && -n "$(git config --global user.email 2>/dev/null)" ]]; then
    ok 'Git identity is set'
  else
    warn 'Git identity is incomplete'
  fi
else
  warn 'git is not installed'
fi

if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then
    ok 'GitHub CLI is authenticated'
  else
    warn 'GitHub CLI needs web authentication'
  fi
else
  warn 'gh is not installed'
fi

if command -v uv >/dev/null 2>&1; then
  ok "uv is available ($(uv --version 2>/dev/null || printf '%s' unknown))"
else
  warn 'uv is not installed'
fi

if $network; then
  if command -v curl >/dev/null 2>&1 && curl --silent --show-error --fail --max-time 8 https://www.baidu.com/ >/dev/null; then
    ok 'domestic HTTPS endpoint'
  else
    fail 'domestic HTTPS endpoint'
  fi
  if command -v curl >/dev/null 2>&1 && curl --silent --show-error --fail --max-time 12 https://github.com/ >/dev/null; then
    ok 'overseas HTTPS endpoint'
  else
    fail 'overseas HTTPS endpoint'
  fi
  if command -v git >/dev/null 2>&1 && git ls-remote --heads https://github.com/Lancetwang/Lancetwang.github.io.git >/dev/null 2>&1; then
    ok 'GitHub Git read operation'
  else
    warn 'GitHub Git read operation failed or repository is unavailable'
  fi
fi

if (( failures > 0 )); then
  printf 'verification failed: %d required check(s)\n' "$failures" >&2
  exit 1
fi
printf '%s\n' 'verification completed'
