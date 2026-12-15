# Used by "mix format" — standalone project.
#
# Styler REWRITES code rather than complaining, so `mix format` has to be run
# before `mix format --check-formatted` can ever pass on a fresh repo. Add
# `Phoenix.LiveView.HTMLFormatter` if this project has HEEx templates.
#
# GENERATED TREES: `.formatter.exs` has no `exclude:`; narrow `inputs:` instead.
# If a generator writes into lib/, list the hand-written paths explicitly:
#
#   inputs: ["{mix,.formatter}.exs", "{config,test}/**/*.{ex,exs}", "lib/*.ex"]
[
  plugins: [Styler],
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"]
]
