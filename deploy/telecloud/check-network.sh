#!/usr/bin/env bash
# Run on the new server first: can it reach everything the deploy and the service need?
# Telecloud is inside Ethio telecom's network, so check before spending time on a build.
set -u

check() {
  local name=$1 url=$2
  local out
  if out=$(curl -sS -o /dev/null 2>/dev/null -w '%{http_code} in %{time_total}s' --max-time 20 "$url" 2>&1); then
    printf '  OK    %-22s %s\n' "$name" "$out"
  else
    printf '  FAIL  %-22s %s\n' "$name" "$out"
  fi
}

echo "Outbound from this server:"
check "Telegram Bot API"   https://api.telegram.org
check "GitHub (code)"      https://github.com/sami-yesha/telenotify.git/info/refs?service=git-upload-pack
check "Docker Hub"         https://registry-1.docker.io/v2/
check "npm registry"       https://registry.npmjs.org/
check "Let's Encrypt"      https://acme-v02.api.letsencrypt.org/directory
check "Ubuntu packages"    http://archive.ubuntu.com/ubuntu/
check "DuckDNS"            https://www.duckdns.org
check "Google sign-in"     https://oauth2.googleapis.com
check "AfroMessage (SMS)"  https://api.afromessage.com

echo
echo "Public IP as the internet sees it: $(curl -sS --max-time 10 https://api.ipify.org || echo unknown)"
echo "Memory: $(free -h | awk '/Mem:/{print $2" total, "$7" available"}'); swap: $(free -h | awk '/Swap:/{print $2}')"
echo "Disk:   $(df -h / | awk 'NR==2{print $4" free of "$2}')"
