#!/bin/bash
# get-secret.sh — Récupère un secret depuis Bitwarden (Vaultwarden)
# Usage: ./get-secret.sh <nom_bitwarden>
# Exemple: ./get-secret.sh telegram_confirm_bot
#
# Portable : pas de chemins durs, pas de tokens en cache.
# Le master password est lu depuis BW_MASTER_PASS (env) ou depuis
# le fichier pointé par BW_MASTER_PASS_FILE (~/.config/hermes-gatekeeper/masterpass)
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper

set -euo pipefail

NAME="$1"
if [ -z "${NAME}" ]; then
    echo "Usage: $0 <nom_bitwarden>" >&2
    exit 1
fi

# ── Chemins portables ──
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="${BW_GATEKEEPER_CONFIG:-${HOME}/.config/hermes-gatekeeper}"
MASTER_PASS_FILE="${BW_MASTER_PASS_FILE:-${CONFIG_DIR}/masterpass}"

# ── Récupérer le master password ──
if [ -n "${BW_MASTER_PASS:-}" ]; then
    # Priorité 1 : variable d'environnement
    :
elif [ -f "${MASTER_PASS_FILE}" ]; then
    # Priorité 2 : fichier de configuration
    BW_MASTER_PASS="$(cat "${MASTER_PASS_FILE}")"
else
    echo "❌ Master password introuvable.
       → Exporte BW_MASTER_PASS ou crée ${MASTER_PASS_FILE} (chmod 600)" >&2
    exit 1
fi
export BW_MASTER_PASS

# ── Login / Unlock Bitwarden ──
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
bw logout &>/dev/null || true
bw login --apikey &>/dev/null || true

BW_SESSION="$(bw unlock --passwordenv BW_MASTER_PASS --raw 2>/dev/null)"
if [ -z "${BW_SESSION}" ]; then
    echo "❌ Impossible de déverrouiller Bitwarden" >&2
    exit 1
fi
export BW_SESSION

# ── Lire le secret ──
bw get password "${NAME}" 2>/dev/null || {
    echo "❌ Secret '${NAME}' introuvable dans Bitwarden" >&2
    exit 1
}