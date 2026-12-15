#!/usr/bin/env bash
#
# Apply David's Elixir standard to a project.
#
#   scripts/apply.sh [--dry-run] [--force] TARGET_DIR
#
# Copies the files that can be copied safely, and prints the one step that cannot
# be automated (the mix.exs edits) rather than guessing at your file.
#
#   --dry-run   show what would change, change nothing
#   --force     overwrite files that already exist (default: skip and warn)
#
# Idempotent: running it twice does nothing the second time.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRY_RUN=0
FORCE=0
TARGET=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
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
act() { if [ "$DRY_RUN" -eq 1 ]; then say "  would ${1}"; else say "  ${1}"; fi; }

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

say "applying Elixir standard to ${TARGET}"
say ""
say "files:"

copy "$REPO_ROOT/elixir/.credo.exs" "$TARGET/.credo.exs"
copy "$REPO_ROOT/elixir/.formatter.exs" "$TARGET/.formatter.exs"
copy "$REPO_ROOT/elixir/ci.yml" "$TARGET/.github/workflows/ci.yml"

# AGENTS.md is never overwritten even with --force: it holds project-specific
# rules that a template cannot know.
if [ -e "$TARGET/AGENTS.md" ]; then
  say "  skipped  AGENTS.md (exists — a project's own rules outrank the template)"
elif [ "$DRY_RUN" -eq 1 ]; then
  say "  would write AGENTS.md (from elixir/AGENTS.header.md)"
else
  cp "$REPO_ROOT/elixir/AGENTS.header.md" "$TARGET/AGENTS.md"
  say "  wrote    AGENTS.md (template — fill in the project-specific sections)"
fi

say ""
say "not automated, do these by hand:"
say "  1. Paste the deps and usage_rules/0 from elixir/mix.exs.fragment into mix.exs"
say "  2. mix deps.get"
say "  3. mix format                 # Styler rewrites on first run; expected"
say "  4. mix usage_rules.sync --yes # generates the managed section of AGENTS.md"
say "  5. Add generated trees to files.excluded in .credo.exs, and narrow"
say "     .formatter.exs inputs: if a generator writes into lib/"
say ""
say "then verify in the order CI runs it:"
say "  mix format --check-formatted && mix compile --warnings-as-errors && mix credo --strict && mix test"
