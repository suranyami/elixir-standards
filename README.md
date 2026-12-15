# elixir-standards

One source of truth for how Elixir projects are set up on my machines, so a repo
created on the laptop and one created on the server start out identical.

The problem this solves: conventions do not travel between machines on their own.
A `.credo.exs` written six months ago sits on one machine, a Hermes skill lives in
a profile directory that is not version-controlled, and the next project silently
gets a *stock* config instead of the good one. Git is the only transport that
works, so the standard lives in a repo.

## What "configured" means

A project has this standard when **all** of these are true. Anything less is a
partial setup and should not be described as done:

| Gate | Check | Failure mode without it |
|---|---|---|
| Formatting rewrites | `.formatter.exs` has `plugins: [Styler]` | Style is argued about in review instead of applied |
| Formatting is checked | CI runs `mix format --check-formatted` | Unformatted code merges |
| Linting gates | `.credo.exs` has `strict: true` | Advisory warnings nobody reads |
| Linting runs | CI runs `mix credo --strict` | The config is decoration |
| Compiler is strict | CI runs `mix compile --warnings-as-errors` | Warnings accumulate until someone turns the flag off |
| Generated code is excluded | generated trees in `files.excluded`, and out of `.formatter.exs` `inputs:` | Lint debt is the generator's, not yours; every bump is a churn diff |
| Generated code is current | CI regenerates and `git diff --exit-code` | A stale artifact compiles fine and ships |
| Agent instructions are generated | `usage_rules` config in `mix.exs`, `AGENTS.md` synced | Hand-maintained instructions drift from `mix.lock` |

## Applying it

```console
$ git clone git@github.com:suranyami/elixir-standards.git ~/src/elixir-standards
$ ~/src/elixir-standards/scripts/apply.sh --dry-run /path/to/project   # look first
$ ~/src/elixir-standards/scripts/apply.sh /path/to/project
```

`apply.sh` copies what can be copied safely and prints the `mix.exs` edits rather
than editing your manifest by guesswork. It never overwrites `AGENTS.md`: a
project's own rules outrank the template.

## What is in `elixir/`

| File | Purpose |
|---|---|
| `.credo.exs` | Stock Credo config plus `strict: true` and generated-tree exclusions. **Add your generators to `files.excluded`.** |
| `.formatter.exs` | Styler as a formatter plugin |
| `mix.exs.fragment` | The dev-only deps and the `usage_rules/0` block |
| `ci.yml` | The gate, in the order that catches the most |
| `AGENTS.header.md` | Template for the hand-written section of a project's `AGENTS.md` |

## Three things that are easy to get wrong

1. **`mix usage_rules.sync` prompts and dies without a TTY.** Always pass `--yes`;
   without it you get `No input detected when asking for confirmation`.
2. **Do not list `:usage_rules` alongside `:elixir, :otp`.** The package's own
   rules already contain both sections, so the output grows a duplicate of each.
   Use `usage_rules: [:elixir, :otp]`.
3. **If a sync dies at the prompt after writing, the next run appends.** You end
   up with two full copies. Delete the file and re-sync; do not try to reconcile
   which half to keep.

## What this repo deliberately does not do

- **No `dialyxir`.** Dialyzer needs a PLT build measured in minutes on arm64, and a
  gate that slow gets skipped. Add it per project when types are doing real work.
- **No CI overrides per project.** If a project needs to skip a gate, it says so in
  its own `AGENTS.md` with a reason, so the exception is reviewable.
- **No machine state.** Nothing here reads `~/` or assumes a hostname; the clone is
  the only input.

## Licence

MIT.
