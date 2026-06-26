#!/bin/bash
# ───────────────────────────────────────────────
# init.sh — Initialisation portable pour tous les scripts
# Source avec : source "$(dirname "$0")/../lib/init.sh"
# ───────────────────────────────────────────────
# Hiérarchie des chemins (env var > config file > default) :
#
#   HERMES_GATEKEEPER_DIR    → racine du projet
#   HERMES_GATEKEEPER_CONFIG → dossier config
#   HERMES_GATEKEEPER_LOGS   → dossier logs
#   BW_MASTER_PASS_FILE      → fichier master password Bitwarden
#   BW_MASTER_PASS           → master password (env var, prioritaire)
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper
# ───────────────────────────────────────────────

set -euo pipefail

# ── Détection du répertoire racine du projet ──
# Fonctionne que init.sh soit sourcé depuis scripts/ ou lib/
_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${_LIB_DIR}/.." && pwd)"
unset _LIB_DIR

# ── Chargement du fichier de config ──
_CONFIG_FILE="${HERMES_GATEKEEPER_CONFIG:-${XDG_CONFIG_HOME:-${HOME}/.config}/hermes-gatekeeper/gatekeeper.conf}"
if [ -f "${_CONFIG_FILE}" ]; then
    source "${_CONFIG_FILE}"
fi
unset _CONFIG_FILE

# ── Définition des répertoires (env > config > default) ──
export HERMES_GATEKEEPER_DIR="${HERMES_GATEKEEPER_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/hermes-gatekeeper}"
export HERMES_GATEKEEPER_CONFIG="${HERMES_GATEKEEPER_CONFIG:-${XDG_CONFIG_HOME:-${HOME}/.config}/hermes-gatekeeper}"
export HERMES_GATEKEEPER_LOGS="${HERMES_GATEKEEPER_LOGS:-${HERMES_GATEKEEPER_DIR}/logs}"

# ── Fichier master password (configurable) ──
export BW_MASTER_PASS_FILE="${BW_MASTER_PASS_FILE:-${HERMES_GATEKEEPER_CONFIG}/masterpass}"

# ── Noms des entrées Bitwarden (configurables) ──
export TELEGRAM_BITWARDEN_ENTRY="${TELEGRAM_BITWARDEN_ENTRY:-telegram_confirm_bot}"
export TELEGRAM_CHAT_BITWARDEN_ENTRY="${TELEGRAM_CHAT_BITWARDEN_ENTRY:-telegram_chat_id}"

# ── Valeurs par défaut ──
export POLL_DEFAULT_TIMEOUT="${POLL_DEFAULT_TIMEOUT:-120}"

# ── Garantir les dossiers ──
mkdir -p "${HERMES_GATEKEEPER_LOGS}" "${HERMES_GATEKEEPER_CONFIG}"

# ── Fonctions utilitaires ──

# logger "TYPE" "ACTION" "CHAT_ID" → log horodaté
logger() {
    local type="$1" action="$2" chat_id="${3:--}"
    local ts
    ts="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "${ts} | ${action} | ${type} | ${chat_id}" >> "${HERMES_GATEKEEPER_LOGS}/confirmations.log"
}

# get_secret "nom_bitwarden" → stdout le secret
get_secret() {
    "${PROJECT_ROOT}/scripts/get-secret.sh" "$1" 2>/dev/null || return 1
}