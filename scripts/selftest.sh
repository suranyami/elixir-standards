#!/usr/bin/env bash
#
# Prove the templates work: create a throwaway Mix project, apply the standard,
# paste the tooling deps, and run the same gates CI runs in a consumer repo.
#
# This is the only test that matters here. A template that "looks right" but
# breaks on `mix credo` costs the next project an afternoon.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say() { printf '\n=== %s\n' "$*"; }

say "creating a fresh project in $WORK/demo"
cd "$WORK"
mix new demo >/dev/null
cd demo

say "applying the standard"
"$REPO_ROOT/scripts/apply.sh" "$PWD"

say "wiring the tooling deps (the step apply.sh refuses to automate)"
python3 - <<'PY'
import re, pathlib
p = pathlib.Path("mix.exs")
s = p.read_text()

s = s.replace("""  defp deps do
    [""", """  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false},
      {:usage_rules, "~> 1.3", only: :dev},
      {:igniter, "~> 0.6", only: :dev},""", 1)

s = s.replace("      deps: deps()", "      deps: deps(),\n      usage_rules: usage_rules()", 1)

s = s.replace("""  defp deps do""", """  defp usage_rules do
    [file: "AGENTS.md", usage_rules: [:elixir, :otp]]
  end

  defp deps do""", 1)

p.write_text(s)
PY

say "mix deps.get"
mix deps.get >/dev/null

say "mix format (Styler rewrites on first run)"
mix format

say "mix usage_rules.sync --yes"
mix usage_rules.sync --yes >/dev/null

say "gates, in CI order"
mix format --check-formatted
mix compile --warnings-as-errors
mix credo --strict
mix test

say "AGENTS.md was generated and has a hand-written header"
head -1 AGENTS.md
grep -q 'usage-rules-start' AGENTS.md

say "OK — templates apply cleanly and every gate passes"
