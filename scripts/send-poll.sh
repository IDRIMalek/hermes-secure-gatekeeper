#!/bin/bash
# send-poll.sh — Sondage Telegram Oui/Non pour confirmation d'actions
# Usage: bash send-poll.sh "Description action" [chat_id] [timeout_secs] [logfile]
# Exit : 0 = confirmé, 1 = refusé/timeout
#
# Sécurité :
#   - Token Telegram lu depuis Bitwarden via get-secret.sh
#   - Aucun token en cache fichier
#   - Log horodaté de chaque confirmation (P2)
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper
set -euo pipefail

# ── Chemins portables ──
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="${HERMES_GATEKEEPER_LOGS:-${HOME}/.local/share/hermes-gatekeeper/logs}"
LOG_FILE="${4:-${LOG_DIR}/confirmations.log}"
mkdir -p "$(dirname "${LOG_FILE}")"

# ── Arguments ──
ACTION="${1:-Action non spécifiée}"
CHAT_ID="${2:-}"
TIMEOUT="${3:-120}"

# ── Récupérer le token Telegram depuis Bitwarden (P1) ──
TOKEN="$(${SCRIPT_DIR}/get-secret.sh "telegram_confirm_bot" 2>/dev/null)" || {
    echo "❌ Token Telegram introuvable dans Bitwarden"
    echo "   → Ajoute une entrée 'telegram_confirm_bot' avec le token de ton bot"
    exit 1
}

# ── Si pas de CHAT_ID, essayer de le lire depuis Bitwarden ──
if [ -z "${CHAT_ID}" ]; then
    CHAT_ID="$("${SCRIPT_DIR}/get-secret.sh" "telegram_chat_id" 2>/dev/null)" || {
        echo "❌ CHAT_ID manquant. Passe-le en arg 2 ou crée 'telegram_chat_id' dans Bitwarden"
        exit 1
    }
fi

TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"
echo "🔐 Sondage : ${ACTION}"

# ── 1. Envoyer le sondage Telegram ──
POLL_RESP="$(curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendPoll" \
  -d "chat_id=${CHAT_ID}" \
  -d "question=🔐 Confirmation: ${ACTION}" \
  -d 'options=["✅ Oui, confirmer","❌ Non, bloquer"]' \
  -d "is_anonymous=false" \
  -d "allows_multiple_answers=false")"

# ── 2. Vérifier la création ──
OK_FLAG="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ok',''))")"
if [ "${OK_FLAG}" != "True" ]; then
    echo "❌ Erreur envoi sondage :"
    echo "${POLL_RESP}"
    echo "${TIMESTAMP} | ${ACTION} | ERREUR_ENVOI | ${CHAT_ID}" >> "${LOG_FILE}"
    exit 1
fi

# ── 3. Extraire message_id ──
MSG_ID="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['message_id'])")"
echo "✅ Sondage #${MSG_ID} envoyé"

# ── 4. Attendre la réponse (via poll-helper.py) ──
python3 "${SCRIPT_DIR}/poll-helper.py" "${TOKEN}" "${CHAT_ID}" "${MSG_ID}" "${TIMEOUT}"
RC=$?

# ── 5. Notifier + Logger (P2) ──
if [ "${RC}" = "0" ]; then
    curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
      -d "chat_id=${CHAT_ID}" \
      -d "text=✅ Confirmé: ${ACTION}" \
      -d "reply_to_message_id=${MSG_ID}" > /dev/null
    echo "✅ CONFIRMÉ"
    echo "${TIMESTAMP} | ${ACTION} | CONFIRMÉ | ${CHAT_ID}" >> "${LOG_FILE}"
    exit 0
else
    curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
      -d "chat_id=${CHAT_ID}" \
      -d "text=❌ Bloqué: ${ACTION}" \
      -d "reply_to_message_id=${MSG_ID}" > /dev/null
    echo "❌ BLOQUÉ"
    echo "${TIMESTAMP} | ${ACTION} | BLOQUÉ | ${CHAT_ID}" >> "${LOG_FILE}"
    exit 1
fi
