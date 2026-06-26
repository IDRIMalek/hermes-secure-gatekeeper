# Intégration Claude Code CLI

Claude Code CLI peut utiliser `send-poll.sh` comme **security gatekeeper** — une confirmation humaine obligatoire avant toute action destructive.

## Principe

1. Claude Code définit un *custom tool* nommé `confirm`
2. Quand Claude veut exécuter une action risquée (rm -rf, deploy prod, delete DB), il appelle `confirm`
3. `send-poll.sh` envoie un sondage Telegram ✅/❌
4. Claude attend le résultat : exit 0 = go, exit 1 = stop

## Configuration

### 1. Installer Hermes Secure Gatekeeper

```bash
git clone https://github.com/IDRIMalek/hermes-secure-gatekeeper.git ~/.local/share/hermes-gatekeeper
cd ~/.local/share/hermes-gatekeeper && bash install.sh
```

### 2. Exporter les variables d'environnement

Ajoute dans `.bashrc` (ou le fichier d'init de Claude Code, ex: `.bash_profile`) :

```bash
export BW_MASTER_PASS="ton_master_password_bitwarden"
export PATH="$HOME/.local/bin:$PATH"
```

### 3. Définir le custom tool dans Claude Code

Crée un fichier de configuration Claude Code (ou édite `~/.claude/settings.json`) :

```json
{
  "tools": {
    "confirm": {
      "description": "Demande une confirmation humaine avant action destructive.",
      "command": "bash $HOME/.local/bin/hermes-confirm \"$1\""
    }
  }
}
```

### 4. Workflow typique

Dans la session Claude Code, le prompt système ou la règle de prudence :

```
Quand tu veux exécuter rm, chmod -x, docker rm -f, DELETE, DROP, ou
toute action destructive, appelle d'abord le tool confirm avec
une description courte en français.
Exemple : confirm("Supprimer le dossier /tmp/cache")
```

## Variables d'environnement supportées

| Variable | Rôle |
|----------|------|
| `BW_MASTER_PASS` | Master password Bitwarden (évite fichier sur disque) |
| `HERMES_GATEKEEPER_LOGS` | Dossier des logs de confirmation |
| `POLL_DEFAULT_TIMEOUT` | Timeout du sondage (défaut: 120s) |

## Exemple de session

```
🧑 Humain : "Nettoie les fichiers temporaires"
🤖 Claude : Je vais supprimer /tmp/cache. D'abord, une confirmation.

🔐 Sondage : Supprimer /tmp/cache (⏱ 120s)
   ✅ Oui, confirmer  |  ❌ Non, bloquer

🧑 Humain : ✅ Oui
🤖 Claude : Confirmé. Suppression en cours...

rm -rf /tmp/cache
✅ Terminé.
```

## Alternative : notification simple

Pour les actions moins critiques (pas de vote nécessaire) :

```json
{
  "notify": {
    "command": "bash $HOME/.local/share/hermes-gatekeeper/scripts/send-confirmation.sh \"$1\""
  }
}
```