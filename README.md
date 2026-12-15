# elixir-standards

One source of truth for how Elixir projects are set up on my machines, so a repo
created on the laptop and one created on the server start out identical.

The problem this solves: conventions do not travel between machines on their own.
A `.credo.exs` written six months ago sits on one machine, a Hermes skill lives in
a profile directory that is not version-controlled, and the next project silently
gets a *stock* config instead of the good one. Git is the only transport that
works, so the standard lives in a repo.

## Provenance

Extracted from the `core` project (a real, gated Elixir umbrella), **general
rules only**. Anything that named a framework, a database, a product or a vendor
was left behind: the CQRS/event-sourcing layout, Ash and Commanded conventions,
projection rules, GraphQL, the domain glossary, deployment, and time tracking all
stay in that repo's own `AGENTS.md`.

What came across: the two-gate hook structure, the Credo config and its custom
check, the formatter setup for both project shapes, the toolchain rules, and the
coding rules in `AGENTS.general.md` — pattern matching over control flow, `Logger`
over `IO.puts`, no process dictionary, timestamp precision, testing discipline,
markdown conventions.

## What "configured" means

A project has this standard when **all** of these are true. Anything less is a
partial setup and should not be described as done:

| Gate | Check | Failure mode without it |
|---|---|---|
| Formatting rewrites | `.formatter.exs` has `plugins: [Styler]` | Style is argued about in review instead of applied |
| Formatting is checked | the gate runs `mix format --check-formatted` | Unformatted code merges |
| Linting runs, strictly | the gate runs `mix credo -a --strict` | The config is decoration |
| God modules are caught | `ModuleLength` in `.credo/checks/` and listed in `enabled:` | 2,000-line modules become normal |
| Compiler is strict | the gate runs `mix compile --warnings-as-errors` | Warnings accumulate until someone turns the flag off |
| Hooks are tracked | `.githooks/` + `core.hooksPath = .githooks` | The gate exists on one machine, in `.git/hooks/`, uncommitted |
| Generated code is excluded | generated trees in `files.excluded`, out of `.formatter.exs` `inputs:` | Lint debt is the generator's, and every bump is a churn diff |
| Generated code is current | regenerate, then `git diff --exit-code` | A stale artifact compiles fine and ships |
| Agent instructions are generated | `usage_rules` config in `mix.exs`, `AGENTS.md` synced | Hand-maintained instructions drift from `mix.lock` |

## Applying it

```console
$ git clone git@github.com:suranyami/elixir-standards.git ~/src/elixir-standards
$ ~/src/elixir-standards/scripts/apply.sh --dry-run /path/to/project   # look first
$ ~/src/elixir-standards/scripts/apply.sh /path/to/project
$ /path/to/project/scripts/setup-githooks.sh
```

`apply.sh` detects umbrella vs standalone and copies the right formatter, copies
what can be copied safely, and prints the `mix.exs` edits rather than editing your
manifest by guesswork. It **never** overwrites `AGENTS.md` — a project's own rules
outrank the template, and overwriting destroys exactly the content worth having.

## What is in `elixir/`

| File | Purpose |
|---|---|
| `.credo.exs` | Credo's generated default plus documented changes: `ModuleLength` enabled, `TagTODO` off, `DuplicatedCode` advisory on arrival, a slot for generated-tree exclusions |
| `.credo/checks/module_length.ex` | The god-module check (`STANDARDS001`, 800 lines default) |
| `.formatter.exs` | Styler, standalone shape |
| `.formatter.umbrella.exs` | Styler plus `subdirectories:`, for `apps_path` projects |
| `mix.exs.fragment` | Dev-only deps, `precommit.fast` / `precommit` aliases, `cli/0`, `mix_test_watch`, dialyzer config |
| `.githooks/pre-commit` | Fast gate: compile-as-errors, format check, strict credo |
| `.githooks/pre-push` | Full gate: `mix precommit` |
| `ci.yml` | The same gate, in the order that catches the most |
| `AGENTS.general.md` | The general coding rules, with a slot at the top for a project's own |

## Four things that are easy to get wrong

1. **Strictness lives in the gate, not the file.** `.credo.exs` ships
   `strict: false` so an interactive `mix credo` shows real problems; the hooks and
   CI run `credo -a --strict`. Keep both in sync, or local and CI disagree about
   what "passing" means.
2. **A custom check that fails to load passes silently.** `requires:` resolves
   paths by hand because an umbrella's `precommit` runs `mix cmd mix precommit`,
   which `cd`s into each app. `scripts/selftest.sh` writes a 900-line module and
   asserts the check fires — do not remove that test.
3. **`mix usage_rules.sync` prompts and dies without a TTY.** Always `--yes`.
   Related: if a sync dies at the prompt *after* writing, the next run appends, so
   you get two full copies. Delete the file and re-sync.
4. **Do not list `:usage_rules` alongside `:elixir, :otp`.** The package's own
   rules already contain both sections, so the output grows a duplicate of each.

## What this repo deliberately does not do

- **No dialyzer in the gate.** Enabling it over an existing codebase surfaces
  pre-existing warnings, and a gate that is red on arrival gets disabled instead of
  satisfied. Clear them first, then add it — the fragment says where it goes.
- **No advisory checks that stay advisory.** Anything shipped with `exit_status: 0`
  should name the ticket that makes it blocking, or it is a permanent exception
  wearing a check's clothes.
- **No CI overrides per project.** If a project must skip a gate, it says so in its
  own `AGENTS.md` with a reason, so the exception is reviewable.
- **No machine state.** Nothing here reads `~/` or assumes a hostname; the clone is
  the only input.

## Licence

MIT.
