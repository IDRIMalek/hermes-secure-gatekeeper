#!/bin/bash
# send-poll.sh — Sondage Telegram Oui/Non pour confirmation d'actions
# Usage: bash send-poll.sh "Description action" [chat_id] [timeout_secs]
# Exit : 0 = confirmé, 1 = refusé/timeout
#
# Configuration (priorité décroissante) :
#   - Variables d'environnement
#   - ~/.config/hermes-gatekeeper/gatekeeper.conf
#   - Valeurs par défaut (voir lib/init.sh)
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper
set -euo pipefail

# ── Charger l'initialisation portable (P3) ──
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/init.sh"

# ── Arguments ──
ACTION="${1:-Action non spécifiée}"
CHAT_ID="${2:-}"
TIMEOUT="${3:-${POLL_DEFAULT_TIMEOUT}}"

# ── Récupérer le token Telegram depuis Bitwarden (P1) ──
TOKEN="$(get_secret "${TELEGRAM_BITWARDEN_ENTRY}")" || {
    echo "❌ Token Telegram introuvable dans Bitwarden"
    echo "   → Ajoute une entrée '${TELEGRAM_BITWARDEN_ENTRY}' avec le token de ton bot"
    echo "   → Ou change TELEGRAM_BITWARDEN_ENTRY dans gatekeeper.conf"
    exit 1
}

# ── Si pas de CHAT_ID, essayer depuis Bitwarden ──
if [ -z "${CHAT_ID}" ]; then
    CHAT_ID="$(get_secret "${TELEGRAM_CHAT_BITWARDEN_ENTRY}" 2>/dev/null)" || {
        echo "❌ CHAT_ID manquant. Passe-le en arg 2 ou crée"
        echo "   '${TELEGRAM_CHAT_BITWARDEN_ENTRY}' dans Bitwarden"
        exit 1
    }
fi

echo "🔐 Sondage : ${ACTION}"

# ── 1. Envoyer le sondage Telegram (P5: timer visible) ──
POLL_RESP="$(curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendPoll" \
  -d "chat_id=${CHAT_ID}" \
  -d "question=🔐 Confirmation: ${ACTION} (⏱ ${TIMEOUT}s)" \
  -d 'options=["✅ Oui, confirmer","❌ Non, bloquer"]' \
  -d "is_anonymous=false" \
  -d "allows_multiple_answers=false")"

# ── 2. Vérifier la création ──
OK_FLAG="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ok',''))")"
if [ "${OK_FLAG}" != "True" ]; then
    echo "❌ Erreur envoi sondage :"
    echo "${POLL_RESP}"
    logger "ERREUR_ENVOI" "${ACTION}" "${CHAT_ID}"
    exit 1
fi

# ── 3. Extraire message_id ──
MSG_ID="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['message_id'])")"
echo "✅ Sondage #${MSG_ID} envoyé"

# ── 4. Attendre la réponse (P5: loop re-sondage) ──
RETRY_COUNT=0
MAX_RETRIES=3
while true; do
    python3 "${PROJECT_ROOT}/scripts/poll-helper.py" "${TOKEN}" "${CHAT_ID}" "${MSG_ID}" "${TIMEOUT}"
    RC=$?

    if [ "${RC}" = "42" ] && [ "${RETRY_COUNT}" -lt "${MAX_RETRIES}" ]; then
        RETRY_COUNT=$((RETRY_COUNT + 1))
        logger "RETRY_${RETRY_COUNT}" "${ACTION}" "${CHAT_ID}"
        echo "🔄 Re-sondage #${RETRY_COUNT}..."

        # Envoyer un nouveau sondage
        POLL_RESP="$(curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendPoll" \
          -d "chat_id=${CHAT_ID}" \
          -d "question=🔐 Re-sondage #${RETRY_COUNT}: ${ACTION} (⏱ ${TIMEOUT}s)" \
          -d 'options=["✅ Oui, confirmer","❌ Non, bloquer"]' \
          -d "is_anonymous=false" \
          -d "allows_multiple_answers=false")"

        OK_FLAG="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ok',''))")"
        if [ "${OK_FLAG}" != "True" ]; then
            echo "❌ Erreur re-sondage"
            logger "ERREUR_RESONDAGE" "${ACTION}" "${CHAT_ID}"
            exit 1
        fi

        MSG_ID="$(echo "${POLL_RESP}" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['message_id'])")"
        echo "✅ Nouveau sondage #${MSG_ID} envoyé"
        continue
    fi

    break
done

# ── 5. Notifier + Logger (P2) ──
if [ "${RC}" = "0" ]; then
    curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
      -d "chat_id=${CHAT_ID}" \
      -d "text=✅ Confirmé: ${ACTION}" \
      -d "reply_to_message_id=${MSG_ID}" > /dev/null
    echo "✅ CONFIRMÉ"
    logger "CONFIRMÉ" "${ACTION}" "${CHAT_ID}"
    exit 0
else
    curl -s "https://api.telegram.org/bot${TOKEN}/sendMessage" \
      -d "chat_id=${CHAT_ID}" \
      -d "text=❌ Bloqué: ${ACTION}" \
      -d "reply_to_message_id=${MSG_ID}" > /dev/null
    echo "❌ BLOQUÉ"
    logger "BLOQUÉ" "${ACTION}" "${CHAT_ID}"
    exit 1
fi