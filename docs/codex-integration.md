# Intégration Codex CLI

Codex CLI (OpenAI) peut utiliser `send-confirmation.sh` comme **pre-action hook** pour notifier l'humain avant qu'une action critique ne soit exécutée.

## Principe

1. Codex CLI exécute des commandes bash dans un environnement sandboxé
2. Avant toute action destructive, un script défini comme *pre-hook* envoie une notification Telegram
3. L'humain voit la notification et peut surveiller, annuler, ou laisser faire

## Configuration

### 1. Installer Hermes Secure Gatekeeper

```bash
git clone https://github.com/IDRIMalek/hermes-secure-gatekeeper.git ~/.local/share/hermes-gatekeeper
cd ~/.local/share/hermes-gatekeeper && bash install.sh
```

### 2. Définir une fonction shell utilitaire

Ajoute dans `~/.bashrc` ou dans le fichier de configuration de Codex CLI :

```bash
# ── Security gatekeeper pour Codex CLI ──
export BW_MASTER_PASS="ton_master_password_bitwarden"
confirm() {
    bash ~/.local/share/hermes-gatekeeper/scripts/send-poll.sh "$1"
}
notify() {
    bash ~/.local/share/hermes-gatekeeper/scripts/send-confirmation.sh "$1"
}
```

### 3. Prompt système pour Codex

Au début de chaque session Codex, fournis cette règle :

```
Avant toute commande destructive (rm -rf, DELETE, DROP TABLE,
docker rm -f, chmod -R 777), exécute d'abord :
   confirm "Description de l'action"

Pour les actions que je dois juste voir (pas de blocage), utilise :
   notify "Description"

Attends le résultat avant de continuer.
```

## Variables d'environnement

| Variable | Rôle |
|----------|------|
| `BW_MASTER_PASS` | Master password Bitwarden |
| `HERMES_GATEKEEPER_LOGS` | Logs de confirmation |
| `POLL_DEFAULT_TIMEOUT` | Timeout (défaut: 120s) |

## Différence Claude Code vs Codex

| Aspect | Claude Code | Codex CLI |
|--------|-------------|-----------|
| Mode d'intégration | Custom tool JSON | Fonction shell + prompt |
| Confirmation | Sondage Telegram ✅/❌ | Sondage ou simple notification |
| Blocage natif | Oui (exit code) | Non (recommandation) |

## Exemple

```
🧑 Humain : "Supprime les logs de la semaine dernière"

🤖 Codex (vérification) :
   🔐 Sondage : Supprimer logs /var/log/app/ (⏱ 120s)
   ✅ Oui, confirmer  |  ❌ Non, bloquer

🧑 Humain : ✅ Oui

🤖 Codex :
   find /var/log/app/ -name "*.log" -mtime +7 -delete
   ✅ Terminé
```