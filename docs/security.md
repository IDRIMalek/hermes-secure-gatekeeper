# Architecture de sécurité

## Principes fondamentaux

### 1. Zero-trust

L'agent LLM n'a jamais confiance implicite :

| Flux | Canal | Confiance |
|------|-------|-----------|
| Lecture token | warden-mcp → Bitwarden | 🔒 Lecture seule |
| Confirmation | Telegram Poll | 👤 Humain requis |
| Exécution sudo | Terminal (manuel) | 🚫 Agent bloqué |

### 2. Séparation des bots Telegram

```
┌─────────────────┐     ┌──────────────────┐
│ Bot principal     │     │ Bot confirmation  │
│ @Assistant_IDRI   │     │ @hermes_malek_sec │
│ (Gateway Hermes)  │     │ (Script dédié)   │
├─────────────────┤     ├──────────────────┤
│ Chat normal       │     │ Sondages Oui/Non │
│ Long-polling actif│     │ Pas de polling    │
└─────────────────┘     └──────────────────┘
```

Pourquoi deux bots ?
- **Évite le conflit 409** : Telegram refuse deux connexions long-polling simultanées
- **Isolation** : Le bot de confirmation ne fait QUE des sondages
- **Simplicité** : Pas de gestion d'état complexe

### 3. Flux Bitwarden

```
Agent LLM
  │
  ├── get-secret.sh (lecture Bitwarden)
  │     │
  │     ├── "telegram_confirm_bot"   → token Telegram
  │     ├── "telegram_chat_id"       → chat ID (optionnel)
  │     └── (autres secrets)          → extensible
  │
  └── Fichier masterpass (un seul fichier, ~/.config/hermes-gatekeeper/masterpass)
        │
        └── Contient le master password Bitwarden (chmod 600)

🔒 Zéro cache : les tokens ne sont jamais stockés en fichier
📝 Logs : chaque lecture/action est horodatée dans ~/.local/share/hermes-gatekeeper/logs/
```

### 3b. Comparaison : Avant vs Après P1

| Aspect | Avant (cache fichier) | Après (P1 — zéro cache) |
|--------|----------------------|------------------------|
| Token Telegram | Fichier `~/.hermes/secrets/telegram-confirm-token` | Bitwarden uniquement |
| Token GitHub | Fichier `~/.hermes/secrets/github` | Bitwarden uniquement |
| Token OpenRouter | Fichier `~/.hermes/secrets/openrouter` | Bitwarden uniquement |
| Surface d'attaque | 4+ fichiers en clair | 1 seul fichier (masterpass, chmod 600) |
| Persistance | Perdu si backup incomplet | Bitwarden = source of truth |

### 4. Menaces et contre-mesures

| Menace | Risque | Contre-mesure |
|--------|--------|---------------|
| Token volé dans le prompt | Élevé | Jamais écrit, lu via MCP |
| Agent compromis | Moyen | Confirmation Telegram obligatoire |
| Attaque MITM | Faible | HTTPS pour Telegram API |
| Vol du fichier de secrets | Élevé | Chiffrement au repos + permissions 600 |
| Ingénierie sociale | Moyen | Sondage obligatoire pour toute action critique |

### 5. Recommandations

- Stocke le master password Bitwarden dans un gestionnaire de mot de passe
- Utilise un bot Telegram DÉDIÉ pour les confirmations
- Ne JAMAIS mettre le mot de passe sudo dans Bitwarden
- Active la 2FA sur ton compte Bitwarden
- Sauvegarde régulière de `~/.hermes/secrets/`