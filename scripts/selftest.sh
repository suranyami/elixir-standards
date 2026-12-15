#!/usr/bin/env bash
#
# Prove the templates work: create a throwaway Mix project, apply the standard,
# wire the tooling the way the fragment says to, and run the same gates a
# consumer repo runs. Then prove the ModuleLength check actually fires, because a
# custom Credo check that silently fails to load is worse than none.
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
git init -q   # setup-githooks.sh needs a repo

say "applying the standard"
"$REPO_ROOT/scripts/apply.sh" "$PWD"

say "wiring mix.exs (the step apply.sh refuses to automate)"
python3 - <<'PY'
import pathlib

p = pathlib.Path("mix.exs")
s = p.read_text()

s = s.replace("""  defp deps do
    [""", """  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false},
      {:usage_rules, "~> 1.3", only: :dev},
      {:igniter, "~> 0.6", only: :dev},""", 1)

s = s.replace(
    "      deps: deps()",
    """      deps: deps(),
      aliases: aliases(),
      usage_rules: usage_rules()""",
    1,
)

s = s.replace("""  defp deps do""", """  # The plain (non-umbrella) alias list from the fragment's comment.
  defp aliases do
    [
      "precommit.fast": [
        "compile --warnings-as-errors",
        "format --check-formatted",
        "credo -a --strict"
      ],
      precommit: ["precommit.fast"]
    ]
  end

  defp usage_rules do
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

say "mix precommit.fast — exactly what the pre-commit hook runs"
mix precommit.fast
mix test

say "AGENTS.md: project section on top, generated section below"
head -1 AGENTS.md
grep -q 'usage-rules-start' AGENTS.md
grep -q '## Project-specific rules' AGENTS.md

say "hooks are tracked and executable"
[ -x .githooks/pre-commit ] && [ -x .githooks/pre-push ]
bash -n .githooks/pre-commit && bash -n .githooks/pre-push

say "setup-githooks.sh points git at them"
"$PWD"/scripts/setup-githooks.sh
[ "$(git config core.hooksPath)" = ".githooks" ]

say "ModuleLength check is loaded and fires (a check that fails to load passes silently)"
python3 -c "
import pathlib
lines = ['defmodule Bloat do']
lines += ['  def f%d, do: %d' % (i, i) for i in range(900)]
lines.append('end')
pathlib.Path('lib/bloat.ex').write_text('\n'.join(lines) + '\n')
"
wc -l lib/bloat.ex
# NOTE: credo exits non-zero when it finds the issue, and `set -o pipefail` would
# make the pipeline fail even though grep matched. Capture first, judge after —
# the exit code is the expected result here, not a failure.
credo_out="$(mix credo -a --strict 2>&1 || true)"
if printf '%s' "$credo_out" | grep -q 'Module is .* lines long'; then
  say "ModuleLength fired as expected"
else
  say "FAIL: ModuleLength did not fire — the custom check is not loaded"
  exit 1
fi

rm -f lib/bloat.ex

say "OK — templates apply cleanly, every gate passes, and the custom check works"
