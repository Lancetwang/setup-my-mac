#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf '%s\n' 'ERROR: setup-my-mac currently supports macOS only.' >&2
  exit 2
fi

status() {
  printf '%-18s %s\n' "$1" "$2"
}

printf '%s\n' 'setup-my-mac preflight'
printf '%s\n' '--------------------'
status 'macOS' "$(sw_vers -productVersion 2>/dev/null || printf '%s' unknown)"
status 'architecture' "$(uname -m)"

if xcode-select -p >/dev/null 2>&1; then
  status 'command line tools' "installed ($(xcode-select -p 2>/dev/null))"
else
  status 'command line tools' 'MISSING — run xcode-select --install and finish the macOS prompt'
fi

if [[ -n "${HOME:-}" && -w "$HOME" ]]; then
  status 'home directory' 'writable'
else
  status 'home directory' 'NOT WRITABLE'
fi

for command_name in brew git gh python3 pip3 uv curl shasum; do
  if command -v "$command_name" >/dev/null 2>&1; then
    status "$command_name" "$(command -v "$command_name")"
  else
    status "$command_name" 'not found (may be installed later)'
  fi
done

if [[ -d "/Applications/Ghostty.app" ]]; then
  status 'Ghostty.app' 'present'
else
  status 'Ghostty.app' 'not found (may be installed later)'
fi

if [[ -d "/Applications/Clash Verge.app" || -d "/Applications/Clash Verge Rev.app" ]]; then
  status 'Clash Verge' 'present'
else
  status 'Clash Verge' 'not found (bootstrap required)'
fi

status 'user config root' "$HOME/.config"
status 'Codex config' "$HOME/.codex"

printf '\n%s\n' 'This check is read-only. Missing optional tools are reported, not treated as errors.'
