#!/usr/bin/env bash
# Fail when amp-plugin/code-reviewer or its skill, amp-plugin/skills/code-reviewer,
# changed since <base> but its PLUGIN_VERSION
# did not go up. code-reviewer-server offers an update to any running plugin
# older than the one its release was built with, so a change without a bump
# would never reach installed copies.
#
# usage: scripts/check-plugin-version.sh <base commit>
set -euo pipefail

cd "$(dirname "$0")/.."

BASE="${1:-}"
PLUGIN=amp-plugin/code-reviewer
SKILL=amp-plugin/skills/code-reviewer
if [[ -z "$BASE" || "$BASE" =~ ^0+$ ]] || ! git cat-file -e "$BASE^{commit}" 2>/dev/null; then
  echo "No base commit to compare against; skipping the plugin version check."
  exit 0
fi

if git diff --quiet "$BASE" HEAD -- "$PLUGIN" "$SKILL"; then
  echo "$PLUGIN and $SKILL are unchanged since ${BASE:0:7}."
  exit 0
fi

version() {
  sed -n 's/^const PLUGIN_VERSION = \([0-9][0-9]*\).*/\1/p' | head -1
}
# The plugin was renamed: amp-plugin/prologue, then amp-plugin/code-review.
before="$({ git show "$BASE:$PLUGIN/index.ts" 2>/dev/null ||
  git show "$BASE:amp-plugin/code-review/index.ts" 2>/dev/null ||
  git show "$BASE:amp-plugin/prologue/index.ts" 2>/dev/null || true; } | version)"
after="$(version < "$PLUGIN/index.ts")"
before="${before:-0}"

if [[ -z "$after" ]]; then
  echo "::error file=$PLUGIN/index.ts::$PLUGIN/index.ts must declare const PLUGIN_VERSION = <number>"
  exit 1
fi
if (( after <= before )); then
  echo "::error file=$PLUGIN/index.ts::$PLUGIN or $SKILL changed since ${BASE:0:7}, but PLUGIN_VERSION is still $after. Bump it so installed plugins are offered the update."
  exit 1
fi
echo "PLUGIN_VERSION went from $before to $after."
