#!/usr/bin/env bash
# One-time setup on the server (run with sudo): asks for the backup passphrase and the
# backup bot's token (hidden), finds your Telegram chat id, installs a cron job every
# 6 hours, then runs a first backup. Re-running keeps an existing backup.env.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
chmod 700 "$HERE"/*.sh
ENV="$HERE/backup.env"

if [ ! -f "$ENV" ]; then
  echo "Backup passphrase: every backup is encrypted with it. Save it in your password manager;"
  echo "without it a backup can't be opened. (Leave empty to generate one and print it once.)"
  read -r -s -p "Passphrase: " pass; echo
  if [ -z "$pass" ]; then
    pass="$(openssl rand -base64 24)"
    echo "Generated passphrase (save it now, it won't be shown again): $pass"
  else
    read -r -s -p "Repeat passphrase: " pass2; echo
    [ "$pass" = "$pass2" ] || { echo "Passphrases differ." >&2; exit 1; }
  fi

  echo
  echo "Backup bot: create one with @BotFather, then send it /start from your Telegram."
  read -r -s -p "Backup bot token (hidden): " token; echo
  chat=""
  if [ -n "$token" ]; then
    read -r -p "Sent /start to the bot? Press Enter to continue... " _
    chat="$("$HERE/telegram-chat-id.sh" "$token")"
    case "$chat" in ''|*[!0-9-]*) echo "Couldn't find your chat id: $chat" >&2; exit 1 ;; esac
    echo "Chat id: $chat"
  fi

  umask 077
  {
    echo "BACKUP_PASSPHRASE=$pass"
    echo "BACKUP_TELEGRAM_BOT_TOKEN=$token"
    echo "BACKUP_TELEGRAM_CHAT_ID=$chat"
  } > "$ENV"
  unset pass pass2 token
fi
chmod 600 "$ENV"

echo "15 */6 * * * root $HERE/backup.sh >> /var/log/telenotify-backup.log 2>&1" > /etc/cron.d/telenotify-backup
chmod 644 /etc/cron.d/telenotify-backup
echo "Installed /etc/cron.d/telenotify-backup (every 6 hours, at :15). Running a first backup now..."
"$HERE/backup.sh"
