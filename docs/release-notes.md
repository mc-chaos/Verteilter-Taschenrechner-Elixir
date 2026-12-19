# Release Notes

## Version reconciliation (M1, 2026-12-19)

The documented plan in [workflow.md](workflow.md) section 5 reserves a
baseline tag before the first release, and `CHANGELOG.md` is kept manually.
The planned sequence was M0 = 0.1.0 as the baseline and a minor bump per
milestone, so M1 is 0.2.0. The actual state deviated: `VERSION` still held
0.0.0, no git tag existed at all (not even the M0 baseline), and the
`mix.exs` files already carried 0.1.0. `VERSION` was therefore simply never
updated when M0 was finished; the `mix.exs` values and the documented plan
agree on the M0 baseline. This release sets the version to **0.2.0** (M1)
and aligns every `mix.exs` with it. The missing baseline tag is not created
here: tags are set in the documented post-merge release step, where the
baseline must be reconciled first.
