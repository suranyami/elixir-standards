# Used by "mix format" — umbrella (apps_path) project.
#
# `subdirectories:` is what makes this work for an umbrella: the root only holds
# `mix.exs` and `config/`, and every app formats itself with its own options.
# Add `Phoenix.LiveView.HTMLFormatter` to `plugins:` if any app has HEEx.
[
  plugins: [Styler],
  inputs: ["mix.exs"],
  subdirectories: ["apps/*", "config"]
]
