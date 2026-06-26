#!/bin/bash
# install.sh — Hermes Secure Gatekeeper
# Usage: bash install.sh [target_directory]
set -euo pipefail

INSTALL_DIR="${1:-${HOME}/.local/share/hermes-gatekeeper}"
SCRIPTS_SRC="$(cd "$(dirname "$0")" && pwd)/scripts"
CONFIG_DIR="${HOME}/.config/hermes-gatekeeper"

echo "🔐 Hermes Secure Gatekeeper — Installation"
echo "------------------------------------------"
echo "Scripts → ${INSTALL_DIR}/scripts"
echo "Config  → ${CONFIG_DIR}"
echo "Logs    → ${HOME}/.local/share/hermes-gatekeeper/logs"
echo ""

# Créer les dossiers
mkdir -p "${INSTALL_DIR}/scripts"
mkdir -p "${CONFIG_DIR}"
mkdir -p "${HOME}/.local/share/hermes-gatekeeper/logs"

# Copier les scripts
cp "${SCRIPTS_SRC}/send-poll.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/send-confirmation.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/poll-helper.py" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/get-secret.sh" "${INSTALL_DIR}/scripts/"

# Rendre exécutables
chmod 755 "${INSTALL_DIR}/scripts/"*.sh

# Créer le fichier de config
if [ ! -f "${CONFIG_DIR}/masterpass" ]; then
    echo "# Ajoute ici le master password de Bitwarden (ne JAMAIS commiter)" > "${CONFIG_DIR}/masterpass"
    chmod 600 "${CONFIG_DIR}/masterpass"
    echo ""
    echo "⚠️  Étape manuelle requise :"
    echo "   Édite ${CONFIG_DIR}/masterpass et ajoutes-y"
    echo "   le master password de ton compte Bitwarden."
fi

# Lien symbolique
mkdir -p "${HOME}/.local/bin"
ln -sf "${INSTALL_DIR}/scripts/send-poll.sh" "${HOME}/.local/bin/hermes-confirm" 2>/dev/null || true

echo ""
echo "✅ Installation terminée !"
echo ""
echo "📋 Prochaines étapes :"
echo ""
echo "  1. Ajoute le master password Bitwarden :"
echo "     → ${CONFIG_DIR}/masterpass (chmod 600)"
echo ""
echo "  2. Ajoute ton token Telegram dans Bitwarden :"
echo "     Entrée : 'telegram_confirm_bot' → valeur : token du bot"
echo ""
echo "  3. (Optionnel) Ajoute ton chat ID dans Bitwarden :"
echo "     Entrée : 'telegram_chat_id' → valeur : ton chat ID"
echo ""
echo "  4. Teste :"
echo "     bash ${INSTALL_DIR}/scripts/send-poll.sh \"Hello World\""
echo ""
echo "📖 Docs : https://github.com/IDRIMalek/hermes-secure-gatekeeper"