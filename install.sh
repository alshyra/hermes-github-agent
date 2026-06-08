#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"

echo "==> Installation du skill GitHub Issue & PR Agent..."
echo "    HERMES_HOME = $HERMES_HOME"
echo ""

# ── Copie du skill ──────────────────────────────────────────────
SKILL_DIR="$HERMES_HOME/skills/github-issue-pr-agent"
mkdir -p "$SKILL_DIR"
cp "$REPO_DIR/SKILL.md" "$SKILL_DIR/SKILL.md"
echo "  ✓ Skill copié → $SKILL_DIR/SKILL.md"

# ── Copie du prompt ─────────────────────────────────────────────
PROMPT_DIR="$HERMES_HOME/prompts"
mkdir -p "$PROMPT_DIR"
cp "$REPO_DIR/prompt/gh-plan-approve.txt" "$PROMPT_DIR/gh-plan-approve.txt"
echo "  ✓ Prompt copié → $PROMPT_DIR/gh-plan-approve.txt"

# ── Invite webhook ──────────────────────────────────────────────
echo ""
echo "==> Pour activer le webhook, exécute :"
echo ""
echo '  hermes webhook subscribe rpg-issues \'
echo '    --events "issues,issue_comment,pull_request,pull_request_review_comment" \'
echo '    --prompt "$(cat '"$PROMPT_DIR"'/gh-plan-approve.txt)" \'
echo '    --description "Plan → Hermes approve/fix/review for issues and PRs"'
echo ""
echo "==> Puis configure le webhook GitHub sur ton dépôt :"
echo "    Settings → Webhooks → Add webhook"
echo "    Payload URL : https://ton-domaine/webhooks/rpg-issues"
echo "    Content type : application/json"
echo "    Secret : (ta chaîne HMAC)"
echo "    Events : Issues, Issue comments, Pull requests, Pull request review comments"
echo ""

# ── Vérification ────────────────────────────────────────────────
if command -v hermes &>/dev/null; then
    echo "  ✓ Hermes Agent détecté ($(hermes --version 2>/dev/null || echo '?'))"
else
    echo "  ⚠  hermes introuvable dans le PATH — vérifie que Hermes Agent est installé"
fi

echo "✅ Installation terminée"
