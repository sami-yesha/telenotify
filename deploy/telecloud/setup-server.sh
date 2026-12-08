#!/usr/bin/env bash
# One-time setup of a fresh Telecloud ECS (Ubuntu 24.04, 1 vCPU / 2 GB) for Telenotify.
# Run as root:  bash setup-server.sh
# Safe to re-run: every step checks whether it's already done.
set -euo pipefail

REPO=https://github.com/sami-yesha/telenotify.git
DIR=/opt/telenotify

echo "== Swap (2 GB of RAM is not enough to build the portal) =="
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi
swapon --show

echo "== Packages: Docker, Compose, git, firewall =="
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q docker.io docker-compose-v2 git ufw curl openssl
systemctl enable --now docker
docker --version
docker compose version

echo "== Firewall: SSH, HTTP, HTTPS only =="
ufw allow 22/tcp >/dev/null
ufw allow 80/tcp >/dev/null
ufw allow 443/tcp >/dev/null
ufw allow 443/udp >/dev/null
ufw --force enable >/dev/null
ufw status | sed -n '1,12p'

echo "== Code =="
if [ -d "$DIR/.git" ]; then
  git -C "$DIR" pull --ff-only
else
  git clone --branch main "$REPO" "$DIR"
fi
git -C "$DIR" log -1 --format='%h %s'

echo
echo "Done. Next: bash $DIR/deploy/telecloud/make-env.sh"
