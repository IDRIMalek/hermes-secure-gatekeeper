# 🔐 Hermes Secure Gatekeeper

**Confirmation sécurisée en 2 étapes pour agents LLM**

> Bitwarden (mots de passe) + Telegram (confirmation humaine)
> Provider-agnostic : Hermes, Claude, GPT, DeepSeek, local…

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Status: Production Ready](https://img.shields.io/badge/Status-Production%20Ready-green)

---

## 📖 Pourquoi ce projet ?

Les agents LLM (Hermes, Claude Code, Codex, etc.) ont besoin de **secrets** (tokens API, mots de passe) et parfois de **confirmation humaine** avant des actions critiques.

Ce projet offre une **architecture zero-trust** :

| Problème | Solution |
|----------|----------|
| ✅ Tokens en clair dans les prompts | → Stockage dans **Bitwarden**, lecture via `get-secret.sh` |
| ✅ Agent agit sans ton accord | → **Sondage Telegram** Oui/Non avant chaque action critique |
| ✅ Cache fichier de tokens | → **Zéro cache** : chaque lecture va directement dans Bitwarden |
| ✅ Pas de traçabilité | → **Logs horodatés** de chaque confirmation |
| ✅ Timer invisible | → **Timer visible** dans la question du sondage (⏱ Xs) |
| ✅ Aucun rappel | → **Rappels** automatiques à 50% et 75% du timeout |
| ✅ Abandon après timeout | → **Re-sondage** avec clavier "🔁 Relancer" (3 tentatives max) |
| ✅ Verrouillage fournisseur | → **Provider-agnostic**, fonctionne avec tout LLM |

---

## 🏗️ Architecture

```
Agent LLM (n'importe lequel)
    │
    ├── Lit les tokens → warden-mcp → Bitwarden
    │
    └── Action critique ?
         │
         ▼
    send-poll.sh ──→ Telegram Poll (✅ Oui / ❌ Non)
         │                    │
         │              ┌─────┴─────┐
         │              │           │
         ▼              ▼           ▼
    exit 0          ✅ Oui      ❌ Non
    (Action         (Confirmé)  (Bloqué)
     autorisée)
```

### Flux complet

1. L'agent a besoin d'un **token** → le lit dans Bitwarden via `warden-mcp`
2. L'agent veut une **action critique** → lance `send-poll.sh`
3. Un sondage Telegram apparaît sur ton téléphone
4. Tu votes **✅ Oui** ou **❌ Non**
5. Le script retourne `exit 0` (confirmé) ou `exit 1` (bloqué)
6. L'agent exécute ou annule l'action

---

## 🚀 Installation

```bash
# 1. Cloner le dépôt
git clone https://github.com/IDRIMalek/hermes-secure-gatekeeper.git
cd hermes-secure-gatekeeper

# 2. Installer (copie les scripts, crée les chemins)
bash install.sh

# 3. Configurer Bitwarden
#   - Crée une entrée "telegram_confirm_bot" avec le token de ton bot
#   - Stocke tes tokens API dans Bitwarden

# 4. Configurer Telegram
#   - Crée un bot via @BotFather
#   - Le token dans Bitwarden (nom: telegram_confirm_bot)
#   - Envoie /start à ton bot

# 5. Tester
bash scripts/send-poll.sh "Test installation"  # ← tu reçois un sondage !
```

---

## 📦 Scripts

| Script | Rôle |
|--------|------|
| `scripts/send-poll.sh` | Envoie un sondage ✅/❌ et attend la réponse |
| `scripts/send-confirmation.sh` | Notification simple (pas de vote) |
| `scripts/poll-helper.py` | Helper Python qui écoute la réponse (interne) |
| `scripts/get-secret.sh` | Lit un secret depuis Bitwarden |
| `lib/init.sh` | **Librairie partagée** : configuration, logger, secrets |

### Usage

```bash
# Sondage (vote Oui/Non requis)
bash scripts/send-poll.sh "Redémarrer le serveur"

# Avec chat_id personnalisé
bash scripts/send-poll.sh "Action critique" 1749765412 120

# Notification simple
bash scripts/send-confirmation.sh "Déploiement terminé"
```

### Configuration

**3 niveaux de configuration** (du + prioritaire au -) :

| Niveau | Exemple | Usage |
|--------|---------|-------|
| 1. Variable d'environnement | `export HERMES_GATEKEEPER_LOGS=/custom/logs` | Session, CI, conteneurs |
| 2. Fichier config | `~/.config/hermes-gatekeeper/gatekeeper.conf` | Installation fixe |
| 3. Défaut | `~/.local/share/hermes-gatekeeper/` | Aucune config requise |

Toutes les variables configurables :

| Variable | Défaut | Description |
|----------|--------|-------------|
| `HERMES_GATEKEEPER_DIR` | `~/.local/share/hermes-gatekeeper` | Racine d'installation |
| `HERMES_GATEKEEPER_CONFIG` | `~/.config/hermes-gatekeeper` | Dossier de configuration |
| `HERMES_GATEKEEPER_LOGS` | `${HERMES_GATEKEEPER_DIR}/logs` | Dossier des logs |
| `BW_MASTER_PASS_FILE` | `${HERMES_GATEKEEPER_CONFIG}/masterpass` | Fichier master password |
| `BW_MASTER_PASS` | *(fichier)* | Master password (env var) |
| `TELEGRAM_BITWARDEN_ENTRY` | `telegram_confirm_bot` | Nom de l'entrée Bitwarden pour le token Telegram |
| `TELEGRAM_CHAT_BITWARDEN_ENTRY` | `telegram_chat_id` | Nom de l'entrée Bitwarden pour le chat ID |
| `POLL_DEFAULT_TIMEOUT` | `120` | Timeout par défaut des sondages (secondes) |

### Configuration requise (Bitwarden)

Le système lit **directement dans Bitwarden** — aucun fichier token sur le disque :

| Entrée Bitwarden | Contenu |
|-----------------|---------|
| `telegram_confirm_bot` | Token de ton bot Telegram (créé via @BotFather) |
| `telegram_chat_id` | (Optionnel) Ton chat ID Telegram |

### Logs

Toutes les confirmations sont horodatées dans le dossier configurable `$HERMES_GATEKEEPER_LOGS/confirmations.log` :

```
2026-06-26 15:30:12 | Redémarrer le serveur | CONFIRMÉ | 1749765412
2026-06-26 15:31:05 | Supprimer la base | BLOQUÉ | 1749765412
2026-06-26 15:32:00 | Déploiement prod | NOTIFICATION | 1749765412
```

---

## 🔧 Intégration avec les agents LLM

### Hermes Agent

Ajoute dans ta config MCP :

```yaml
# ~/.hermes/config.yaml
mcp_servers:
  warden:
    url: http://localhost:3005/sse  # warden-mcp
```

Puis dans ton prompt système :

```
Tu disposes de send-poll.sh pour les actions critiques.
Avant toute commande sudo ou destructive :
  1. Envoie un sondage via send-poll.sh "description"
  2. Attends exit 0 (confirmé) avant d'agir
  3. Si exit 1 (bloqué), n'exécute PAS l'action
```

### Claude Code / Codex

Voir les guides dédiés :

- 📘 [Intégration Claude Code CLI](docs/claude-code-integration.md)
- 📘 [Intégration Codex CLI](docs/codex-integration.md)

```bash
# Ajoute ceci à ton workflow
# ~/.claude/settings.json
{
  "tools": [
    {
      "name": "confirm-action",
      "command": "bash /path/to/hermes-secure-gatekeeper/scripts/send-poll.sh"
    }
  ]
}
```

---

## 🔒 Sécurité

| Principe | Détail |
|----------|--------|
| **Zero-trust** | L'agent n'a jamais accès direct aux secrets en clair |
| **Deux facteurs** | Tokens (Bitwarden) + Confirmation humaine (Telegram) |
| **Jamais de sudo** | L'agent ne peut pas exécuter sudo — c'est toi qui tapes |
| **Air gap** | Le bot de confirmation est **dédié** (pas de conflit avec le bot principal) |
| **Traçabilité** | Chaque confirmation est horodatée et loggée |

---

## 🧪 Exemple complet

```bash
# 1. L'agent veut redémarrer le service
bash scripts/send-poll.sh "Redémarrer warden-mcp.service"

# 2. Tu reçois sur Telegram :
#    🔐 Confirmation: Redémarrer warden-mcp.service
#    ✅ Oui, confirmer    ❌ Non, bloquer

# 3. Tu votes ✅ Oui
#    → exit 0 (confirmé)
#    → L'agent exécute : sudo systemctl restart warden-mcp

# 4. Tu votes ❌ Non
#    → exit 1 (bloqué)
#    → L'agent annule, message : "Action bloquée par l'utilisateur"
```

---

## 📄 Licence

MIT — libre d'utiliser, modifier, partager.

---

## 🤝 Contribuer

Les PRs sont les bienvenues ! Voir [CONTRIBUTING.md](CONTRIBUTING.md)

> **Inspiré par** : Hermes Agent, warden-mcp, Bitwarden CLI, Telegram Bot API
