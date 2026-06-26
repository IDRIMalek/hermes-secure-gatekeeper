#!/bin/bash
# send-confirmation.sh — Notification Telegram pour actions critiques
# Usage: bash send-confirmation.sh "Description" [chat_id] [logfile]
#
# Sécurité :
#   - Token Telegram lu depuis Bitwarden via get-secret.sh
#   - Aucun token en cache fichier
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="${HERMES_GATEKEEPER_LOGS:-${HOME}/.local/share/hermes-gatekeeper/logs}"
LOG_FILE="${3:-${LOG_DIR}/confirmations.log}"
mkdir -p "$(dirname "${LOG_FILE}")"

ACTION="${1:-Action non spécifiée}"
CHAT_ID="${2:-}"

# ── Token depuis Bitwarden (P1) ──
TOKEN="$("${SCRIPT_DIR}/get-secret.sh" "telegram_confirm_bot" 2>/dev/null)" || {
    echo "❌ Token Telegram introuvable dans Bitwarden"
    echo "   → Ajoute une entrée 'telegram_confirm_bot'"
    exit 1
}

# ── Chat ID depuis Bitwarden si absent ──
if [ -z "${CHAT_ID}" ]; then
    CHAT_ID="$("${SCRIPT_DIR}/get-secret.sh" "telegram_chat_id" 2>/dev/null)" || {
        echo "❌ CHAT_ID manquant"
        exit 1
    }
fi

TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"
MESSAGE="🔐 Confirmation requise
────────────────────────────
Action : ${ACTION}
Heure  : ${TIMESTAMP}
────────────────────────────
Réponds dans le chat pour confirmer"

# ── Envoyer notification ──
curl -s -X POST "https://api.telegram.org/bot${TOKEN}/sendMessage" \
  -d "chat_id=${CHAT_ID}" \
  -d "text=${MESSAGE}" \
  -d "parse_mode=Markdown" \
  -d "disable_notification=false" > /dev/null

# ── Logger (P2) ──
echo "${TIMESTAMP} | ${ACTION} | NOTIFICATION | ${CHAT_ID}" >> "${LOG_FILE}"
echo "✅ Notification envoyée"