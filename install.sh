#!/bin/bash
# install.sh — Hermes Secure Gatekeeper
# Setup en 1 commande
set -euo pipefail

INSTALL_DIR="${1:-$HOME/.hermes-secure-gatekeeper}"
SCRIPTS_SRC="$(dirname "$0")/scripts"

echo "🔐 Installation de Hermes Secure Gatekeeper"
echo "→ Cible: ${INSTALL_DIR}"
echo ""

# Créer les dossiers
mkdir -p "${INSTALL_DIR}/scripts"
mkdir -p "${INSTALL_DIR}/config"

# Copier les scripts
cp "${SCRIPTS_SRC}/send-poll.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/send-confirmation.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/poll-helper.py" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/get-secret.sh" "${INSTALL_DIR}/scripts/"

# Rendre exécutables
chmod +x "${INSTALL_DIR}/scripts/"*.sh

# Créer le dossier secrets
mkdir -p "${HOME}/.hermes/secrets"
echo "# Ajoute ici les tokens Bitwarden" > "${INSTALL_DIR}/config/secrets.example"

# Créer un lien symbolique
ln -sf "${INSTALL_DIR}/scripts/send-poll.sh" "${HOME}/.local/bin/confirm-action" 2>/dev/null || true

echo "✅ Installation terminée !"
echo ""
echo "Prochaines étapes :"
echo "  1. Ajoute ton token Telegram dans Bitwarden (nom: telegram_confirm_bot)"
echo "  2. Envoie /start à ton bot de confirmation"
echo "  3. Teste : bash ${INSTALL_DIR}/scripts/send-poll.sh \"Test\""
echo ""
echo "Documentation : https://github.com/IDRIMalek/hermes-secure-gatekeeper"