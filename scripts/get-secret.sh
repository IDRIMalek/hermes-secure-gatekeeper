#!/bin/bash
# get-secret.sh — Récupère un secret depuis Bitwarden (Vaultwarden)
# Usage: ./get-secret.sh <nom_bitwarden>
# Exemple: ./get-secret.sh telegram_confirm_bot
#
# Portable : pas de chemins durs, pas de tokens en cache.
# Configuration via lib/init.sh (env vars > gatekeeper.conf > defaults)
#
# Projet : https://github.com/IDRIMalek/hermes-secure-gatekeeper

set -euo pipefail

# ── Charger l'initialisation portable (P3) ──
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/init.sh"

NAME="$1"
if [ -z "${NAME}" ]; then
    echo "Usage: $0 <nom_bitwarden>" >&2
    exit 1
fi

# ── Récupérer le master password (env > file) ──
if [ -n "${BW_MASTER_PASS:-}" ]; then
    # Priorité 1 : variable d'environnement
    :
elif [ -f "${BW_MASTER_PASS_FILE}" ]; then
    # Priorité 2 : fichier de configuration
    BW_MASTER_PASS="$(cat "${BW_MASTER_PASS_FILE}")"
else
    echo "❌ Master password introuvable.
       → Exporte BW_MASTER_PASS ou crée ${BW_MASTER_PASS_FILE} (chmod 600)" >&2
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