# AGENTS.md

Read this before changing code in this repository.

## Project-specific rules

<!--
PUT THIS PROJECT'S RULES HERE, at the top, so they are read first and win where
they conflict with the general rules below. Good candidates: the module layout,
what a request must never do, licence constraints, where generated code lives,
which tests need a database or a running service, and the exact command that
counts as "checked".

Delete this comment block and write the section. An AGENTS.md that is only the
general half has wasted the half that matters.
-->

## General Elixir rules

The rest of this file came from `elixir-standards`: rules that apply to any
Elixir project, with everything domain-specific removed. These apply to **any** Elixir project; a project's own `AGENTS.md` adds
to them and may override them, and the project's rules win.

Nothing here is about a framework, a database or a product. If a rule mentions a
named module from one codebase, it does not belong in this file.

## Pattern matching over control flow

`cond`, `case` and `if` are the last resort, not the first tool.

- **Never `cond`** — use multiple function heads with guards.
- **Never `case`** when a function head or `with` will do the same job.
- **Never `if/else` to branch on the shape of data** — match it in the head.
- **Use `with`** to chain `{:ok, _}` / `{:error, _}` instead of nesting `case`.
- In resolvers, controllers and handlers, match the expected shape in the head:
  `def resolve(_parent, %{id: id}, ctx)` — not `case Map.get(args, :id)`.

```elixir
# WRONG
def format_age(seconds) do
  cond do
    seconds < 60 -> "just now"
    seconds < 3600 -> "#{div(seconds, 60)}m ago"
    true -> "#{div(seconds, 3600)}h ago"
  end
end

# RIGHT
def format_age(seconds) when seconds < 60, do: "just now"
def format_age(seconds) when seconds < 3600, do: "#{div(seconds, 60)}m ago"
def format_age(seconds), do: "#{div(seconds, 3600)}h ago"
```

```elixir
# WRONG — case where the head can match
def resolve(_parent, args, ctx) do
  case Map.get(args, :id) do
    nil -> {:error, :missing}
    id -> do_thing(id, ctx)
  end
end

# RIGHT
def resolve(_parent, %{id: id}, ctx), do: do_thing(id, ctx)
```

## Logging, never printing

**`Logger` only. `IO.puts` and `IO.warn` are never acceptable in application
code, workers, background jobs or Mix tasks.**

The logger is filterable, correlatable and level-controlled; `IO.puts` bypasses
all of it and cannot be turned off in production.

- `Logger.info/1` — progress and informational messages.
- `Logger.warning/1` — recoverable problems: skipped records, unexpected but
  non-fatal state.
- `Logger.error/1` — failures that need an operator.

The only exception would be a task that writes to the terminal before the Logger
pipeline exists. In practice `app.start` runs first, so that case does not arise.

```elixir
# WRONG
IO.puts("Importing file #{file}")
IO.warn("Skipping record with missing id")

# RIGHT
Logger.info("Importing file #{file}")
Logger.warning("Skipping record with missing id")
```

## Extract repetition immediately

If the same block appears more than once, extract a private helper **in the same
change**. Not "later", not "when there are three of them".

This is exactly what `Credo.Check.Design.DuplicatedCode` measures; the check is
advisory on arrival for the reason described in `.credo.exs`, not because
duplication is acceptable.

## Never the process dictionary

Pass state explicitly. A struct threaded through function signatures is
reviewable; a process-dictionary write is invisible at the call site and breaks
the moment work moves to another process.

```elixir
# WRONG
# MyApp.Context.put_org(org_id)   ← never do this
def create_entity(collection_id, attrs), do: ...   # reads the dictionary internally

# RIGHT
def create_entity(%MyApp.Context{} = ctx, collection_id, attrs) do
  cmd = %CreateEntity{organization_id: ctx.organization_id, collection_id: collection_id}
  MyApp.CommandedApp.dispatch(cmd, metadata: MyApp.Context.to_metadata(ctx))
end
```

In a background job there is no caller to inherit from, so put the ids in the
job args and rebuild the context inside `perform/1`:

```elixir
def perform(%Oban.Job{args: %{"organization_id" => org_id}}) do
  ctx = MyApp.Context.new(org_id)
  ...
end
```

## Timestamps

- Schemas use `:utc_datetime_usec`. Microsecond precision, end to end.
- **Never `DateTime.truncate/2`** — in tests or application code. Truncation
  hides the precision bug you are about to ship, and comparisons that "needed" it
  are usually the ones that were wrong.
- In the UI, **relative time is the default** (`Timex.from_now/1`, a
  `relative_time` component). Show an exact formatted time when the exact value,
  or the sender's local offset, is the point.
- Never render a raw `DateTime` struct or an ISO8601 string into a template.

```elixir
# WRONG
DateTime.truncate(inserted_at, :second)
{entity.inserted_at}

# RIGHT
<.relative_time at={entity.inserted_at} />
```

## Testing

- **Factories, not hand-built structs.** One factory module, `insert/1`,
  `insert/2`, `build/1`, `build/2`. Use `Faker` inside factories for realistic
  values, never in test bodies.
- **`start_supervised!/1`** for processes owned by a test.
- **Never `Process.sleep/1`.** It is a race condition with a delay attached: it
  is either too short (flaky) or too slow (in every run, forever). Assert on the
  effect you are waiting for, or subscribe before acting.
- In LiveView tests use `has_element?/2` and `element/2`, never raw HTML string
  matching — markup changes are not behaviour changes.

```elixir
# RIGHT
organization = insert(:organization)
user = insert(:user, organization_id: organization.id)

# WRONG — hand-built struct
organization = %MyApp.Accounts.Organization{id: Ecto.UUID.generate(), name: "Test"}
```

## Markdown

Two rules that lint gates enforce and writers keep re-tripping over:

- **Tables use a single space of padding**, never visually aligned columns.
  Write `| # | Description |` and `| --- | --- |`.
- **Never a line that is *entirely* bold or italic.** Markdown reads it as an
  attempted heading. Use a real heading, or make part of the line plain text
  (`State initialized: *2026-03-19*`).

## Where documents go

- Design specs and implementation plans live under `docs/<area>/` — the area they
  are about.
- **Never a directory named after the authoring tool** (`docs/superpowers/`,
  `docs/agent/`, and so on). Plans are project documents, not artifacts of
  whichever tool wrote them.

## Gates that are red on arrival are not gates

The single most useful lesson in this file.

Enabling a check over an existing codebase surfaces pre-existing findings. A gate
that fails on code nobody in this change wrote will be disabled within a week,
and then nobody is gated at all. So:

- **Start advisory.** `exit_status: 0` on a Credo check, or the check listed but
  disabled with a comment naming the ticket.
- **File the clean-up.** A finding list with no owner is a permanent exception.
- **Then flip it to blocking**, as its own change, once the list is empty.
- **Say which state you are in**, in the config, next to the check. "Disabled"
  and "disabled until X" are very different instructions to the next reader.

The same reasoning is why dialyzer is absent from `precommit` in the reference
project: enabling it surfaced 22 pre-existing warnings across 12 files, so it is
run manually until that is cleared. Documenting that beats a permanently red job.

## Toolchain and docs

- **`mise` for versions.** `mise.toml` is committed and declares the
  Elixir/Erlang versions; `mise.local.toml` is gitignored and holds local
  overrides and secrets. Hooks wrap `mix` with `mise exec --` when mise is
  present, so the same hooks work with or without it.
- **Look library docs up, do not recall them.** `mix usage_rules.docs Mod.fun`
  and `mix usage_rules.search_docs "query"` read the actual installed versions.
  For a version-pinned dependency, recall is a guess with a confident tone.

## File size

A file over ~800 lines is a god module doing too much. Extract a cohesive piece
rather than raising the limit — this is enforced by `ModuleLength`
(`.credo/checks/module_length.ex`). Raising `max_lines` is allowed with a ticket
to split, recorded in `.credo.exs` beside the entry.
