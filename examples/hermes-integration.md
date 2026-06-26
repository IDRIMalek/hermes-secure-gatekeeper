# Intégration Hermes Agent

## Configuration MCP (warden-mcp)

Ajoute warden-mcp à ta configuration Hermes :

```bash
hermes mcp add warden --url http://localhost:3005/sse
hermes mcp test warden
```

## Prompt système

Ajoute ce bloc dans ton prompt Hermes (système) :

```
## Règles de sécurité

1. **Secrets** : Utilise warden-mcp (keychain_get_password) pour TOUS les tokens.
   Ne demande jamais un token en clair à l'utilisateur.

2. **Actions critiques** : Avant toute commande destructive (sudo, delete, restart) :
   a. Lance `bash /path/to/hermes-secure-gatekeeper/scripts/send-poll.sh "Description"`
   b. Attends exit 0 (confirmé) ou exit 1 (bloqué)
   c. N'agis qu'après exit 0

3. **Sudo** : Ne JAMAIS exécuter sudo. Donne la commande exacte à l'utilisateur.
```

## Variables d'environnement

```bash
# Dans ~/.hermes/config.yaml ou .env
TELEGRAM_CONFIRM_BOT_TOKEN=<token du bot de confirmation>
TELEGRAM_CONFIRM_CHAT_ID=1749765412
HERMES_SECURE_GATEKEEPER_PATH=/path/to/hermes-secure-gatekeeper
```

## Exemple de workflow

```yaml
# ~/.hermes/profiles/manager/config.yaml
mcp_servers:
  warden:
    url: http://localhost:3005/sse
```