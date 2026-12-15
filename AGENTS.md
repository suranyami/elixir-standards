# AGENTS.md — elixir-standards

Templates and a script for setting up Elixir projects. Nothing here runs in a
consumer's runtime; the artifacts are copied into other repos.

## Rules

- **Every file in `elixir/` must be a working config, not a sketch.** These get
  copied verbatim into real projects, so a plausible-looking line that Credo or
  Mix rejects is worse than no template at all. Change one at a time and prove it
  with `scripts/selftest.sh`.
- **`apply.sh` stays boring.** It copies files it can copy completely and refuses
  to guess at `mix.exs`. Do not teach it to rewrite a manifest: a half-merged
  `deps/0` is a class of bug that surfaces weeks later.
- **Never overwrite a project's `AGENTS.md`.** The template is a starting point;
  the project's own rules win, and an overwrite destroys exactly the content that
  made the file worth having.
- **Say which part is stock.** `.credo.exs` is Credo's generated default plus two
  deliberate changes, and the header says so. Do not let a reader believe these
  are hand-authored rules.

## Check before pushing

```console
$ scripts/selftest.sh
```
