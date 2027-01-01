#!/usr/bin/env bash
set -euo pipefail

config=$(docker compose config --format json)

check_port() {
  local option=$1 protocol=$2 published=$3 target
  target=$(jq -er --arg protocol "$protocol" --arg published "$published" '
    .services["tor-socks-proxy"].ports[]
    | select(.host_ip == "127.0.0.1" and .protocol == $protocol and .published == $published)
    | .target
  ' <<< "$config") || {
    echo "Missing Compose mapping for 127.0.0.1:$published/$protocol" >&2
    exit 1
  }

  if ! awk -v key="$option" -v addr="0.0.0.0:$target" \
      '$1 == key && $2 == addr { found = 1 } END { exit !found }' torrc; then
    echo "Compose forwards $published/$protocol to $target, which does not match $option in torrc" >&2
    exit 1
  fi
}

check_port DNSPort udp 8853
check_port SocksPort tcp 9150
