#!/usr/bin/env bash
# Prints the chat id of whoever last messaged the bot. Send your backup bot /start first.
#   ./telegram-chat-id.sh <bot-token>
set -euo pipefail
TOKEN="${1:?Usage: telegram-chat-id.sh <bot-token>}"
API="https://api.telegram.org/bot${TOKEN}"

me="$(curl -sS -m 20 "$API/getMe")"
case "$me" in *'"ok":true'*) ;; *) echo "Telegram rejected the token: $(echo "$me" | grep -o '"description":"[^"]*"')"; exit 0 ;; esac
bot="$(echo "$me" | grep -o '"username":"[^"]*"' | cut -d'"' -f4)"

updates="$(curl -sS -m 20 "$API/getUpdates")"
case "$updates" in
  *'"ok":true'*) ;;
  *) echo "@$bot: $(echo "$updates" | grep -o '"description":"[^"]*"') (is this a bot another server uses with a webhook? use a new bot)"; exit 0 ;;
esac
echo "$updates" | grep -o '"chat":{"id":-\{0,1\}[0-9]*' | tail -1 | grep -o -- '-\{0,1\}[0-9]*$' \
  || echo "No messages for @$bot yet: open t.me/$bot, press Start, then run this again."
