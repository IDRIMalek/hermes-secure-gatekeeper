#!/bin/bash
# get-secret.sh — Récupère un secret depuis Bitwarden (Vaultwarden) de façon 100% locale
# Usage: ./get-secret.sh <nom>
# Exemple: ./get-secret.sh github
#
# Le token ne quitte JAMAIS la machine — il est utilisé localement par l'assistant
# pour les commandes shell, sans jamais transiter par le cloud.

set -e

NAME="$1"
if [ -z "$NAME" ]; then
    echo "Usage: $0 <nom_du_secret>"
    exit 1
fi

# XDG_CONFIG_HOME pointe vers le vrai home (contourne la virtualisation Hermes)
export XDG_CONFIG_HOME=/home/malek/.config
export BW_MASTER_PASS=$(cat /home/malek/.hermes/secrets/bw-masterpass)

# Login si pas déjà fait
bw login hamou.malek@proton.me --passwordenv BW_MASTER_PASS 2>/dev/null || true

# Unlock pour obtenir la session
BW_SESSION=$(bw unlock --passwordenv BW_MASTER_PASS --raw 2>/dev/null)
export BW_SESSION

# Récupérer le mot de passe
bw get password "$NAME" 2>/dev/null || echo "NOT_FOUND"