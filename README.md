# Hermes GitHub Agent 🤖🐱

Skill [Hermes Agent](https://hermes-agent.nousresearch.com) pour automatiser
complètement le workflow GitHub : webhook → plan → approve → implémentation → PR.

> Poste un plan sur chaque nouvelle issue. Tu commentes `Hermes approve`,
> il implémente, commit, push et ouvre une PR. Tout ça sur ta propre infra.

## ✨ Commandes

| Commande | Action |
|---|---|
| `Hermes plan` | Analyse l'issue et poste un plan |
| `Hermes approve` | Implémente le plan et ouvre une PR |
| `Hermes review` | Revue de code inline sur une PR |
| `Hermes fix all` | Corrige tous les retours de review |
| `Hermes fix it` | Corrige une ligne spécifique |
| `Hermes abort` | Annule l'opération |
| `Hermes retry` | Relance après échec |

## 🛡️ Sécurité

Deux protections sont actives :

1. **Vérification de l'auteur** — seul le propriétaire du dépôt GitHub
   (`sender.login`) peut envoyer des commandes.
2. **Anti-boucle** — chaque commentaire du bot contient `<!-- hermes -->`
   pour éviter les boucles infinies.

## 🧠 Second Brain

Le skill maintient un dossier `.hermes/` à la racine du workspace avec
le state, les plans, les décisions et les patterns découverts — tout ça
versionné en Markdown sauf les fichiers `.json` (gitignorés).

## 📦 Installation

### Prérequis

- [Hermes Agent](https://hermes-agent.nousresearch.com) installé et configuré
- Un serveur accessible depuis GitHub (pour recevoir les webhooks)
- `gh` CLI authentifié sur le compte du dépôt

### Procédure

```bash
# 1. Cloner ce dépôt
git clone https://github.com/alshyra/hermes-github-agent.git
cd hermes-github-agent

# 2. Lancer l'install (copie les fichiers + instructions)
./install.sh

# 3. Créer la subscription webhook (cf. output de install.sh)
hermes webhook subscribe rpg-issues \
  --events "issues,issue_comment,pull_request,pull_request_review_comment" \
  --prompt "$(cat ~/.hermes/prompts/gh-plan-approve.txt)" \
  --description "Plan → Hermes approve/fix/review for issues and PRs"

# 4. Configurer le webhook GitHub
# Dans les settings de ton dépôt → Webhooks → Add webhook
# URL : https://ton-domaine/webhooks/rpg-issues
# Secret : (la chaîne HMAC affichée par hermes webhook list)
# Events : Issues, Issue comments, Pull requests, Pull request review comments
```

### Variables à personnaliser

Dans le fichier `prompt/gh-plan-approve.txt`, remplace `alshyra` par
**ton nom d'utilisateur GitHub** (ligne 20 et 23 environ).

## 🏗️ Architecture

```
GitHub (issue/PR) ──webhook──► Hermes Agent
                                    │
                              lit l'issue/PR
                              poste un plan
                                    │
Utilisateur ──"Hermes approve"────►│
                                    │
                              implémente
                              push → PR
                                    │
                              CI/CD → déploiement
```

## 🔗 Liens

- [Article de blog dédié](https://blog.alshyra.fr/posts/hermes-github-workflow/)
- [Hermes Agent](https://hermes-agent.nousresearch.com)
- [Documentation des webhooks Hermes](https://hermes-agent.nousresearch.com/docs)

## 📄 Licence

MIT — fait avec 🐱 par [alshyra](https://github.com/alshyra)
