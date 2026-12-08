#!/usr/bin/env bash
# Writes deploy/.env.production for a fresh server: generates every secret, asks for the
# values only you have (bot tokens, Google, SMTP). Tokens are read hidden.
# Run on the server:  bash /opt/telenotify/deploy/telecloud/make-env.sh
set -euo pipefail

cd "$(dirname "$0")/.."
OUT=.env.production
if [ -f "$OUT" ]; then
  echo "$OUT already exists; not overwriting it (it holds ENCRYPTION_KEY)." >&2
  exit 1
fi

ask() {      # ask VAR "question" [default]
  local var=$1 q=$2 def=${3:-} v
  read -r -p "$q${def:+ [$def]}: " v
  printf -v "$var" '%s' "${v:-$def}"
}
secret() {   # secret VAR "question"   (hidden input, may be empty)
  local var=$1 q=$2 v
  read -r -s -p "$q (hidden, Enter to skip): " v; echo
  printf -v "$var" '%s' "$v"
}

echo "Domains: both must already point at this server's public IP."
ask API_DOMAIN    "API domain"    api.telenotify.et
ask PORTAL_DOMAIN "Portal domain" telenotify.et
ask ACME_EMAIL    "Email for Let's Encrypt certificates"
ask OPERATOR_EMAILS "Operator emails (comma-separated, can open /admin)"

echo
echo "Bots from @BotFather. Each bot may be used by ONE server only."
secret SANDBOX_BOT_TOKEN "Sandbox bot token"
secret PASS_BOT_TOKEN    "Telenotify Pass bot token"
secret SETUP_BOT_TOKEN   "Setup bot token (Create my bot)"

echo
echo "Google sign-in (redirect URI: https://$PORTAL_DOMAIN/api/auth/google/callback)"
ask    GOOGLE_CLIENT_ID     "Google client ID"
secret GOOGLE_CLIENT_SECRET "Google client secret"

echo
secret SMTP_URL "SMTP URL, e.g. smtps://user:pass@smtp-relay.brevo.com:465"
ask    MAIL_FROM "Sender" "Telenotify <no-reply@$PORTAL_DOMAIN>"

hex() { openssl rand -hex 32; }
umask 077
cat > "$OUT" <<EOF
API_DOMAIN=$API_DOMAIN
PORTAL_DOMAIN=$PORTAL_DOMAIN
ACME_EMAIL=$ACME_EMAIL

POSTGRES_PASSWORD=$(hex)

# Back this up somewhere safe: without it, bot tokens and customers' data can't be decrypted.
ENCRYPTION_KEY=$(openssl rand -base64 32)
SANDBOX_WEBHOOK_SECRET=$(hex)

SANDBOX_BOT_TOKEN=$SANDBOX_BOT_TOKEN
SANDBOX_DAILY_MESSAGE_LIMIT=100
SANDBOX_LINKED_CUSTOMER_LIMIT=10

PASS_BOT_TOKEN=$PASS_BOT_TOKEN
PASS_WEBHOOK_SECRET=$(hex)

SETUP_BOT_TOKEN=$SETUP_BOT_TOKEN
SETUP_WEBHOOK_SECRET=$(hex)

GOOGLE_CLIENT_ID=$GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET=$GOOGLE_CLIENT_SECRET

SMTP_URL=$SMTP_URL
MAIL_FROM=$MAIL_FROM

LINK_TOKEN_TTL_MINUTES=10080
OPERATOR_EMAILS=$OPERATOR_EMAILS
OPERATOR_TELEGRAM_CHAT_ID=
AUTO_SUSPEND_MIN_BLOCKS=10
AUTO_SUSPEND_BLOCK_RATIO=0.3
EOF

echo
echo "Wrote deploy/$OUT (readable by root only)."
echo "Copy ENCRYPTION_KEY somewhere safe now:  grep ENCRYPTION_KEY $PWD/$OUT"
echo
echo "Start it:  cd $PWD && COMPOSE_PARALLEL_LIMIT=1 docker compose --env-file $OUT up -d --build"
