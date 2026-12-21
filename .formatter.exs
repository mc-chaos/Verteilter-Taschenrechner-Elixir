# Used by "mix format"
#
# The umbrella's apps live under apps/, so their code is listed here
# explicitly. Subdirectories with their own .formatter.exs are not used:
# without one, ":subdirectories" formats nothing.
#
# apps/*/test is intentionally not listed: test files belong to the Prover
# lane and are not reformatted from here.
[
  locals_without_parens: [
    plug: 1,
    plug: 2,
    socket: 2,
    socket: 3,
    pipe_through: 1,
    live: 2,
    add: 1,
    add: 2,
    add: 3,
    field: 2,
    field: 3,
    rpc: 3
  ],
  inputs: [
    "mix.exs",
    "config/*.exs",
    "apps/*/mix.exs",
    "apps/*/{config,lib}/**/*.{ex,exs}",
    "apps/*/priv/**/*.exs"
  ]
]
