#!/bin/bash
# send-confirmation.sh — Notification Telegram pour actions critiques
# Usage: bash send-confirmation.sh "Description" [chat_id]
#
# Sécurité :
#   - Token Telegram lu depuis Bitwarden via get-secret.sh (via lib/init.sh)
#   - Aucun token en cache fichier
#   - Log horodaté via la fonction logger() de init.sh
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper
set -euo pipefail

# ── Charger l'initialisation portable (P3) ──
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/init.sh"

ACTION="${1:-Action non spécifiée}"
CHAT_ID="${2:-}"

# ── Token depuis Bitwarden (P1) ──
TOKEN="$(get_secret "${TELEGRAM_BITWARDEN_ENTRY}")" || {
    echo "❌ Token Telegram introuvable dans Bitwarden"
    echo "   → Ajoute une entrée '${TELEGRAM_BITWARDEN_ENTRY}'"
    exit 1
}

# ── Chat ID depuis Bitwarden si absent ──
if [ -z "${CHAT_ID}" ]; then
    CHAT_ID="$(get_secret "${TELEGRAM_CHAT_BITWARDEN_ENTRY}")" || {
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

# ── Logger (P2) via init.sh ──
logger "NOTIFICATION" "${ACTION}" "${CHAT_ID}"
echo "✅ Notification envoyée"