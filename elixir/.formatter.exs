# Used by "mix format".
#
# Styler rewrites rather than complains, so `mix format` must be run before
# `mix format --check-formatted` ever has a chance of passing on a fresh repo.
#
# GENERATED TREES: `.formatter.exs` has no `exclude:` option — you narrow
# `inputs:` instead. List the hand-written directories explicitly rather than
# using `{lib,test}/**/*.{ex,exs}` if a generator writes into lib/:
#
#   inputs: ["{mix,.formatter}.exs", "{config,test}/**/*.{ex,exs}", "lib/*.ex"]
[
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"],
  plugins: [Styler]
]
