---
name: github-issue-pr-agent
description: "GitHub webhook → agent Hermes autonome sur issues et PRs. Plan → approve → implement + review inline + fix"
version: 1.0.1
author: alshyra
tags: [github, webhook, issues, pull-requests, automation, review, fix]
---

# GitHub Issue & PR Agent

Workflow autonome pour que Hermes Agent gère les issues et PRs GitHub :
poste un plan, attend `Hermes approve`, implémente, ouvre une PR.
Supporte aussi la revue de code inline (`Hermes review`), la correction
des retours (`Hermes fix all`) et la correction ligne par ligne
(`Hermes fix it`).

## Architecture

```
GitHub (issue/PR)
    │ webhook POST
    ▼
Hermes Agent (webhook gateway)
    │ lit l'issue/PR via gh CLI
    │ propose un plan dans un commentaire
    ▼
Utilisateur lit le plan
    │ commente "Hermes approve"
    ▼
Hermes Agent exécute le plan
    │ push → CI → merge
    ▼
Déploiement automatique
```

- **Events GitHub** : `issues`, `issue_comment`, `pull_request`, `pull_request_review_comment`
- **Mapping event → comportement** :
  | Event | Action | Déclenche |
  |---|---|---|
  | `issues` | `opened` | Nouvelle issue → poste un plan |
  | `pull_request` | `opened` | PR ouverte → distingue : **user avec commits** → review code, **bot/PR vide** → plan |
  | `issue_comment` | `created` | Commentaire sur issue/PR → commande Hermes |
  | `pull_request_review_comment` | `created` | Réponse à commentaire inline → `Hermes fix it` |
- **Anti-boucle + Sécurité** : tag `<!-- hermes -->` dans les commentaires du bot + vérification `sender.login`
- **Livraison** : résumé WhatsApp (optionnel), contenu toujours sur GitHub

## Commandes disponibles

Toutes insensibles à la casse. À poster en commentaire sur l'issue ou la PR.

| Commande | Action |
|---|---|
| `Hermes plan` | Poste un plan d'implémentation sur l'issue |
| `Hermes approve` | Implémente le plan et ouvre une PR |
| `Hermes review` | Revue inline sur la PR |
| `Hermes fix all` | Corrige tous les retours de la review |
| `Hermes fix it` | Corrige la ligne spécifique d'un commentaire inline |
| `Hermes abort` | Annule l'opération en cours |
| `Hermes retry` | Relance l'implémentation |

## Sécurité

Le bot vérifie `sender.login` avant toute action. Seul le propriétaire du dépôt
GitHub peut envoyer des commandes. Les commentaires des autres utilisateurs
sont ignorés silencieusement.

Le tag `<!-- hermes -->` est ajouté à la fin de chaque commentaire posté par
le bot, et sert à détecter ses propres messages pour éviter les boucles.

## Second Brain intégré (`.hermes/` dans le repo)

Chaque repo avec webhook activé se voit doté d'un dossier `.hermes/` à sa
racine, qui sert de **second brain** pour l'agent :

```
repo/.hermes/
├── Issues/
│   ├── 3.json              ← state cache (gitignored)
│   ├── 3-plan.md           ← plan avec [[wiki-links]] vers Resources
│   └── 3-review.md         ← analyse / revue
├── PRs/
│   └── 5-review.md
├── Areas/
│   └── README.md           ← contexte du repo, stack, conventions
├── Resources/
│   ├── patterns.md         ← patterns réutilisables découverts
│   └── stack.md            ← stack technique, décisions d'archi
└── Archives/               ← issues/PRs fermées déplacées ici
```

### Workflow pour l'agent

1. **Avant toute action**, vérifie si `.hermes/Issues/<N>.json` existe → charge le state
2. Si pas de cache, il lit tous les commentaires GitHub pour reconstruire le contexte
3. Il sauvegarde plans, décisions, analyses en `.md` avec `[[liens]]` entre fichiers
4. Quand il découvre un pattern récurrent → l'extrait dans `Resources/`
5. À la fermeture d'une issue/PR → archive dans `Archives/`

Ajouter au `.gitignore` du repo :
```gitignore
.hermes/**/*.json
```

Les `.md` sont versionnés — ils font partie de la connaissance du projet.

## Setup

### 1. Copier les fichiers

```bash
# Copier le skill
cp SKILL.md ~/.hermes/skills/github-issue-pr-agent/

# Copier le prompt
mkdir -p ~/.hermes/prompts
cp prompt/gh-plan-approve.txt ~/.hermes/prompts/
```

### 2. Créer la subscription webhook

```bash
hermes webhook subscribe rpg-issues \
  --events "issues,issue_comment,pull_request,pull_request_review_comment" \
  --prompt "$(cat ~/.hermes/prompts/gh-plan-approve.txt)" \
  --description "Plan → Hermes approve/fix/review for issues and PRs"
```

> **Note :** Le flag `--prompt` attend le contenu texte, pas un chemin de fichier.

### 3. Configurer le webhook GitHub

Sur le repo cible, via l'API :

```bash
YOUR_HOOKS_URL="https://votre-domaine.com/webhooks/rpg-issues"
HMAC_SECRET="votre-secret-ici"

gh api repos/<owner>/<repo>/hooks --method POST \
  --field name="web" \
  --field active=true \
  --field events:json='["issues","issue_comment","pull_request","pull_request_review_comment"]' \
  --field config:json='{"url":"'"$YOUR_HOOKS_URL"'","content_type":"json","secret":"'"$HMAC_SECRET"'","insecure_ssl":"0"}'
```

Ou manuellement dans GitHub → Settings → Webhooks du dépôt.

### 4. Routage Traefik (si derrière reverse proxy)

```yaml
# dynamic.yml
http:
  routers:
    hooks:
      rule: Host(`hooks.votre-domaine.fr`)
      service: hooks
  services:
    hooks:
      loadBalancer:
        servers:
          - url: http://<HOST_IP>:8644
```

## Vérification

```bash
# Test health
curl https://hooks.votre-domaine.fr/health

# Voir la subscription
hermes webhook list

# Tester avec un POST factice
hermes webhook test rpg-issues
```

## Pièges à éviter

1. **Le terminal tool doit être disponible** : le webhook agent a besoin du terminal pour git, gh, etc.
2. **Contenu sur GitHub, pas ailleurs** : le prompt interdit à l'agent de renvoyer le contenu du plan/de l'analyse ailleurs que sur GitHub.
3. **Mise à jour du secret HMAC** : chaque `hermes webhook remove` + `subscribe` change le secret. Le webhook GitHub doit être mis à jour à chaque fois.
4. **Ne pas filtrer par nom d'utilisateur** : si le bot et l'utilisateur partagent le même compte GitHub, filtrer par auteur bloquerait les commandes. Utiliser le tag `<!-- hermes -->` + `sender.login` à la place.
