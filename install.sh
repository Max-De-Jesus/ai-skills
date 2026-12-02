#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_SKILLS="$SCRIPT_DIR/skills"
TARGET_SKILLS="$HOME/.gemini/config/skills"

mkdir -p "$TARGET_SKILLS"
echo "Synchronisation des skills vers $TARGET_SKILLS ..."
cp -R "$REPO_SKILLS"/. "$TARGET_SKILLS"/
COUNT=$(find "$TARGET_SKILLS" -mindepth 1 -maxdepth 1 -type d | wc -l)
echo "Termine : $COUNT skills installes dans $TARGET_SKILLS"
