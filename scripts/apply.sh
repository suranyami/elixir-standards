#!/usr/bin/env bash
#
# Apply the Elixir standard to a project.
#
#   scripts/apply.sh [--dry-run] [--force] TARGET_DIR
#
# Copies what can be copied safely, picks the umbrella or standalone formatter
# automatically, and prints the one step that cannot be automated (the mix.exs
# edits) rather than guessing at your manifest.
#
#   --dry-run   show what would change, change nothing
#   --force     overwrite files that already exist (default: skip and report)
#
# Idempotent: a second run reports skips and changes nothing.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRY_RUN=0
FORCE=0
TARGET=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) TARGET="$1" ;;
  esac
  shift
done

TARGET="${TARGET:-.}"

if [ ! -d "$TARGET" ]; then
  echo "not a directory: $TARGET" >&2
  exit 1
fi

if [ ! -f "$TARGET/mix.exs" ]; then
  echo "refusing: $TARGET has no mix.exs (this standard is for Mix projects)" >&2
  exit 1
fi

say() { printf '%s\n' "$*"; }

copy() {
  local src="$1" dst="$2"
  if [ -e "$dst" ] && [ "$FORCE" -eq 0 ]; then
    say "  skipped  ${dst#"$TARGET"/} (exists; --force to overwrite)"
    return
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    say "  would write ${dst#"$TARGET"/}"
  else
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    say "  wrote    ${dst#"$TARGET"/}"
  fi
}

UMBRELLA=0
if grep -q 'apps_path:' "$TARGET/mix.exs" 2>/dev/null; then UMBRELLA=1; fi

say "applying the Elixir standard to ${TARGET}"
say "project type: $([ "$UMBRELLA" -eq 1 ] && echo umbrella || echo standalone)"
say ""
say "files:"

copy "$REPO_ROOT/elixir/.credo.exs" "$TARGET/.credo.exs"
copy "$REPO_ROOT/elixir/.credo/checks/module_length.ex" "$TARGET/.credo/checks/module_length.ex"

if [ "$UMBRELLA" -eq 1 ]; then
  copy "$REPO_ROOT/elixir/.formatter.umbrella.exs" "$TARGET/.formatter.exs"
else
  copy "$REPO_ROOT/elixir/.formatter.exs" "$TARGET/.formatter.exs"
fi

copy "$REPO_ROOT/elixir/.githooks/pre-commit" "$TARGET/.githooks/pre-commit"
copy "$REPO_ROOT/elixir/.githooks/pre-push" "$TARGET/.githooks/pre-push"
copy "$REPO_ROOT/scripts/setup-githooks.sh" "$TARGET/scripts/setup-githooks.sh"
copy "$REPO_ROOT/elixir/ci.yml" "$TARGET/.github/workflows/ci.yml"

if [ "$DRY_RUN" -eq 0 ]; then
  chmod +x "$TARGET/.githooks/pre-commit" "$TARGET/.githooks/pre-push" \
    "$TARGET/scripts/setup-githooks.sh" 2>/dev/null || true
fi

# AGENTS.md is never overwritten, not even with --force: it accumulates a
# project's own rules, which a template cannot know and must not destroy.
if [ -e "$TARGET/AGENTS.md" ]; then
  say "  skipped  AGENTS.md (exists — a project's own rules outrank the template)"
elif [ "$DRY_RUN" -eq 1 ]; then
  say "  would write AGENTS.md (general rules + room for project-specific ones)"
else
  cp "$REPO_ROOT/elixir/AGENTS.general.md" "$TARGET/AGENTS.md"
  say "  wrote    AGENTS.md (general rules — add a project-specific section)"
fi

say ""
say "not automated, do these by hand:"
say "  1. Paste the deps, aliases and usage_rules/0 from elixir/mix.exs.fragment"
say "     into mix.exs. Keep the cmd-based aliases for an umbrella; use the plain"
say "     alias list (in the fragment's comment) otherwise."
say "  2. mix deps.get"
say "  3. scripts/setup-githooks.sh     # core.hooksPath = .githooks"
say "  4. mix format                    # Styler rewrites on first run; expected"
say "  5. mix usage_rules.sync --yes    # generates the managed AGENTS.md section"
say "  6. Add generated trees to files.excluded in .credo.exs, and narrow"
say "     .formatter.exs inputs: if a generator writes into lib/"
say ""
say "then verify in the order CI runs it:"
say "  mix precommit.fast && mix test"
