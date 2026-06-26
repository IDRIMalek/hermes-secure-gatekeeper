#!/bin/bash
# install.sh — Hermes Secure Gatekeeper
# Usage: bash install.sh [target_directory]
set -euo pipefail

INSTALL_DIR="${1:-${HOME}/.local/share/hermes-gatekeeper}"
SCRIPTS_SRC="$(cd "$(dirname "$0")" && pwd)/scripts"
LIB_SRC="$(cd "$(dirname "$0")" && pwd)/lib"
CONFIG_SRC="$(cd "$(dirname "$0")" && pwd)/config"
CONFIG_DIR="${HOME}/.config/hermes-gatekeeper"

echo "🔐 Hermes Secure Gatekeeper — Installation"
echo "------------------------------------------"
echo "Binaires → ${INSTALL_DIR}/scripts"
echo "Librairie → ${INSTALL_DIR}/lib"
echo "Config   → ${CONFIG_DIR}"
echo "Logs     → ${HOME}/.local/share/hermes-gatekeeper/logs"
echo ""

# ── Créer les dossiers ──
mkdir -p "${INSTALL_DIR}/scripts"
mkdir -p "${INSTALL_DIR}/lib"
mkdir -p "${CONFIG_DIR}"
mkdir -p "${HOME}/.local/share/hermes-gatekeeper/logs"

# ── Copier les scripts ──
cp "${SCRIPTS_SRC}/send-poll.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/send-confirmation.sh" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/poll-helper.py" "${INSTALL_DIR}/scripts/"
cp "${SCRIPTS_SRC}/get-secret.sh" "${INSTALL_DIR}/scripts/"

# ── Copier la librairie partagée (P3) ──
cp "${LIB_SRC}/init.sh" "${INSTALL_DIR}/lib/"

# ── Déployer la config par défaut (ne pas écraser l'existante) ──
if [ ! -f "${CONFIG_DIR}/gatekeeper.conf" ]; then
    cp "${CONFIG_SRC}/gatekeeper.conf" "${CONFIG_DIR}/"
    echo "📄 Config créée : ${CONFIG_DIR}/gatekeeper.conf"
fi

# ── Rendre exécutables ──
chmod 755 "${INSTALL_DIR}/scripts/"*.sh

# ── Créer le fichier master password (template, ne pas écraser) ──
if [ ! -f "${CONFIG_DIR}/masterpass" ]; then
    echo "# Ajoute ici le master password de Bitwarden (chmod 600)" > "${CONFIG_DIR}/masterpass"
    chmod 600 "${CONFIG_DIR}/masterpass"
    echo ""
    echo "⚠️  Étape manuelle requise :"
    echo "   Édite ${CONFIG_DIR}/masterpass et ajoutes-y"
    echo "   le master password de ton compte Bitwarden."
    echo "   (Ou utilise BW_MASTER_PASS en variable d'environnement)"
fi

# ── Lien symbolique dans PATH ──
mkdir -p "${HOME}/.local/bin"
ln -sf "${INSTALL_DIR}/scripts/send-poll.sh" "${HOME}/.local/bin/hermes-confirm" 2>/dev/null || true

echo ""
echo "✅ Installation terminée !"
echo ""
echo "📋 Prochaines étapes :"
echo ""
echo "  1. Configure ton master password Bitwarden :"
echo "     ${CONFIG_DIR}/masterpass  ou  export BW_MASTER_PASS=..."
echo ""
echo "  2. Ajoute le token Telegram dans Bitwarden"
echo "     (entrée 'telegram_confirm_bot')"
echo ""
echo "  3. Teste :"
echo "     hermes-confirm \"Hello World\"
echo "     # ou : bash ${INSTALL_DIR}/scripts/send-poll.sh \"Hello\""
echo ""
echo "📖 Documentation : https://github.com/IDRIMalek/hermes-secure-gatekeeper"