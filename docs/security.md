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
  ├── warden-mcp (MCP server, port 3005)
  │     │
  │     ├── keychain_get_password("openrouter")   → token API
  │     ├── keychain_get_password("huggingface")   → token API
  │     └── keychain_get_password("github")        → token API
  │
  └── get-secret.sh (fallback si MCP indisponible)
        │
        └── bw get password → stdout

⚠️ NOREVEAL = true : le serveur MCP ne révèle PAS les secrets
   (contourné par le script fallback si nécessaire)
```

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