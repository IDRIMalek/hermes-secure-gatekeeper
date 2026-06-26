#!/bin/bash
# send-confirmation.sh
# Envoie une notification Telegram pour actions critiques
# Usage: bash send-confirmation.sh "Description de l'action" [channel_id]
set -euo pipefail

TOKEN=$(cat /home/malek/.hermes/secrets/telegram-token)
CHAT_ID="${2:-1749765412}"
ACTION="${1:-Action non specifiee}"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

MESSAGE="🔐 Confirmation requise
────────────────────────────
Action : ${ACTION}
Session : WebUI (manager)
Heure : ${TIMESTAMP}
────────────────────────────
Repond dans le chat pour confirmer"

# Envoyer via Telegram API
curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendMessage" \
  -d "chat_id=${CHAT_ID}" \
  -d "text=${MESSAGE}" \
  -d "parse_mode=Markdown" \
  -d "disable_notification=false"
