#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf '%s\n' 'ERROR: this helper supports macOS only.' >&2
  exit 2
fi

explicit_port=""
check=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --port)
      [[ $# -ge 2 ]] || { printf '%s\n' '--port requires a value' >&2; exit 2; }
      explicit_port="$2"
      shift 2
      ;;
    --check)
      check=true
      shift
      ;;
    -h|--help)
      printf '%s\n' 'Usage: discover_clash_proxy.sh [--port PORT] [--check]'
      exit 0
      ;;
    *)
      printf 'unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

is_valid_port() {
  [[ "$1" =~ ^[1-9][0-9]{0,4}$ ]] && (( 10#$1 <= 65535 ))
}

port=""
if [[ -n "$explicit_port" ]]; then
  is_valid_port "$explicit_port" || { printf '%s\n' 'invalid local port' >&2; exit 2; }
  port="$explicit_port"
else
  config_paths=(
    "$HOME/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/config.yaml"
    "$HOME/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/profiles/配置.yaml"
    "$HOME/.config/clash/config.yaml"
  )
  for config_path in "${config_paths[@]}"; do
    [[ -f "$config_path" ]] || continue
    # Prefer mixed-port because it accepts both HTTP and SOCKS clients.
    port="$(awk '/^[[:space:]]*mixed-port:[[:space:]]*[0-9]+([[:space:]]*#.*)?$/ {gsub(/#.*/, "", $2); print $2; exit}' "$config_path")"
    if [[ -z "$port" ]]; then
      port="$(awk '/^[[:space:]]*port:[[:space:]]*[0-9]+([[:space:]]*#.*)?$/ {gsub(/#.*/, "", $2); print $2; exit}' "$config_path")"
    fi
    if [[ -z "$port" ]]; then
      port="$(awk '/^[[:space:]]*http-port:[[:space:]]*[0-9]+([[:space:]]*#.*)?$/ {gsub(/#.*/, "", $2); print $2; exit}' "$config_path")"
    fi
    if [[ -n "$port" ]] && is_valid_port "$port"; then
      break
    fi
    port=""
  done
fi

if [[ -z "$port" ]]; then
  printf '%s\n' 'No Clash local HTTP/mixed port found. Inspect the running Clash profile/UI.' >&2
  exit 1
fi

proxy_url="http://127.0.0.1:$port"
if $check; then
  curl --proxy "$proxy_url" --silent --show-error --fail --max-time 5 https://www.baidu.com/ >/dev/null
fi

printf '%s\n' "$proxy_url"
