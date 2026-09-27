# CLAUDE.md — project context for nascar-driver-metric

Read this before making changes. It captures decisions already made in
conversation so you don't have to re-litigate them or guess.

## What this project is

An equipment-adjusted NASCAR Cup Series driver skill metric — answering
"how good is this driver, separate from the car/team they're in." Modeled
on Formula 1 driver-vs-constructor research, specifically:

van Kesteren, E.-J. & Bergkamp, T. (2023). "Bayesian Analysis of Formula
One Race Results: Disentangling Driver Skill and Constructor Advantage."
JQAS 19(4), 273-293. Code: github.com/vankesteren/f1model

Also relevant: Bell, Smith, Sabel & Jones (2016), "Formula for success,"
JQAS 12(2) — the earlier multilevel model this paper builds on.

## Scope decisions (already settled, don't re-ask)

- **Series/era:** NASCAR Cup Series, Gen 6, post-charter: **2016-2021**
  (6 seasons). Post-charter chosen because "team" has a clean, official
  definition from 2016 onward; before that, team identity is murkier
  (owner vs. car number vs. organization).
- **2020 is included**, not excluded, despite being a confound
  (compressed schedule, no qualifying for most of the season, empty
  grandstands, unusual tracks added). Flagged with an `is_2020` column
  so sensitivity checks can compare with/without rather than dropping it
  outright — losing a full season hurts driver/team identification more
  than the noise costs.
- **Data source: R's `nascaR.data` package via `rpy2`**, not the
  `nascar-api` Python package. `nascaR.data` is curated, season-complete,
  results-level data (driver/team/finish), sourced from
  DriverAverages.com. It does NOT have lap-by-lap detail — if that's ever
  needed (e.g. green-flag pace, traffic navigation), a different source
  is required. Confirm actual column names by running cell 1 and reading
  the printed `cup_df.columns` output — don't assume the schema without
  checking; `season_col = "Season"` in cell 1 is a guess, not verified.

## Modeling approach: v1 then v2, not either/or

- **v1 (openskill, in progress):** race-by-race Plackett-Luce ratings via
  the `openskill` Python package. Fast, sequential, gives one blended
  `mu`/`sigma` rating per driver. Deliberately does NOT separate driver
  skill from team/car quality — openskill has no native concept of team
  vs. individual contribution the way the target model does. Its value
  here is (a) a fast working baseline, (b) an external sanity check on
  v2's driver rankings later — if the two disagree wildly on a driver,
  that's worth digging into, not proof either one is wrong.
- **v2 (planned, not started):** Bayesian multilevel rank-ordered logit
  / Plackett-Luce model with explicit random effects: driver +
  driver-season + team + team-season, following the van Kesteren &
  Bergkamp structure. This is the model that can actually answer "is
  this driver better than their equipment." Needs `cmdstanpy` or
  `numpyro` (brms has no Python equivalent, and neither library ships a
  rank-ordered-logit/Plackett-Luce likelihood out of the box — implement
  it by hand from the paper's Appendix B equations).
- Do not treat openskill's output as if it answers the driver-vs-team
  question. It doesn't, and shouldn't be presented as if it does.

## DNF / non-finish handling

Run analysis twice and compare, mirroring the paper's Appendix A
sensitivity check:
1. Finishers-only (main analysis)
2. All results included (sensitivity check)

If/when a driver-caused vs. car-caused DNF split is attempted, note that
`nascaR.data` may not carry a detailed enough status field for this —
check what's actually available (`finishing_status` equivalent, if it
exists) before assuming the split is possible. If it isn't, say so rather
than approximating.

## Track type

Gen 6 has meaningfully different competitive dynamics by track type
(drafting tracks like Daytona/Talladega/Atlanta are closer to random;
road courses reward a distinct skill set) more than F1's circuit-type
extension did (which the paper found didn't improve fit and was
dropped). Plan to include a driver-by-track-type random slope in v2
rather than assuming one global driver effect fits all track types.

## Repo layout

- `nascar_driver_metric.ipynb` — single notebook, sections as headers.
  No `src/` package yet (deliberate choice: notebook-only until the
  approach is proven out, refactor later if it grows past one notebook).
- `requirements.txt` — pinned versions, keep them pinned (not `>=`) so
  runs are reproducible. Currently: pandas, numpy, openskill, rpy2,
  jupyter, matplotlib.
- `setup_env.ps1` — one-time `uv venv` + `uv pip install -r
  requirements.txt` setup script for Windows/PowerShell.
- R + the `nascaR.data` package must be installed separately (not a pip
  dependency) — the notebook's install cell checks for and installs the
  R package, but R itself has to already be on the machine and on PATH
  for `rpy2` to find it.

## Working style for this repo

- Scaffold/structure requests mean structure only — headers, empty
  cells, imports. Do not fill in implementation logic unless explicitly
  asked to. This has come up before; don't repeat it.
- Prefer light edits over rewrites once code exists.
- Direct, no hedging, no flattery. Push back on approaches that don't
  hold up rather than deferring.
