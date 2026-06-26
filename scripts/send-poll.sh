#!/bin/bash
# send-poll.sh — Sondage Telegram Oui/Non pour confirmation actions
# Usage: bash send-poll.sh "Description action" [chat_id] [timeout_secs]
# Exit: 0 = confirme, 1 = refuse/timeout
# Projet: github.com/IDRIMalek/hermes-secure-gatekeeper
set -euo pipefail

TOKEN=$(cat /home/malek/.hermes/secrets/telegram-confirm-token)
CHAT_ID="${2:-1749765412}"
ACTION="${1:-Action}"
TIMEOUT="${3:-120}"

echo "🔐 Sondage: ${ACTION}"

# 1. Envoyer le sondage Telegram
POLL_RESP=$(curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendPoll" \
  -d "chat_id=${CHAT_ID}" \
  -d "question=🔐 Confirmation: ${ACTION}" \
  -d "options=[\"✅ Oui, confirmer\",\"❌ Non, bloquer\"]" \
  -d "is_anonymous=false" \
  -d "allows_multiple_answers=false")

# 2. Verifier la creation
OK_FLAG=$(echo "${POLL_RESP}" | python3 -c "import json,sys; print(json.load(sys.stdin).get('ok',''))")
if [ "${OK_FLAG}" != "True" ]; then
  echo "❌ Erreur sondage:"
  echo "${POLL_RESP}"
  exit 1
fi

# 3. Extraire message_id
MSG_ID=$(echo "${POLL_RESP}" | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['message_id'])")
echo "✅ Sondage #${MSG_ID} envoye"

# 4. Attendre la reponse via helper Python
python3 /home/malek/workspace/system/scripts/poll-helper.py "${TOKEN}" "${CHAT_ID}" "${MSG_ID}" "${TIMEOUT}"
RC=$?

# 5. Notifier le resultat
if [ "${RC}" = "0" ]; then
  curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
    -d "chat_id=${CHAT_ID}" \
    -d "text=✅ Confirme: ${ACTION}" \
    -d "reply_to_message_id=${MSG_ID}" > /dev/null
  echo "✅ CONFIRME"
  exit 0
else
  curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
    -d "chat_id=${CHAT_ID}" \
    -d "text=❌ Bloque: ${ACTION}" \
    -d "reply_to_message_id=${MSG_ID}" > /dev/null
  echo "❌ BLOQUE"
  exit 1
fi