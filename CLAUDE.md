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
  is required. Confirmed schema (22 columns): `Season, Race, Track, Name,
  Length, Surface, Finish, Start, Car, Driver, Laps, Led, Status, Team,
  S1, S2, S3, Rating, Win, is_2020` (plus 2 more — see `results.columns`
  in the notebook for the exact full list).
- **R data pull lives in a standalone script (`export_data.R`)**, not
  inline in the notebook via `rpy2`. rpy2 calls into R don't reliably
  respond to Jupyter kernel interrupts (they're C-level calls that bypass
  Python's interrupt signal), so a long/stuck R call can hang the kernel
  with no way to stop it. The notebook just reads the CSV that script
  produces (`data/raw/cup_2016_2021_results.csv`). Run `Rscript
  export_data.R` once (or whenever the pull needs refreshing) before
  running the notebook. `rpy2` is still used inline for one thing: a
  cheap install-check cell that makes sure the `nascaR.data` R package is
  installed before the pull script needs it.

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

`nascaR.data`'s `Status` field IS granular enough to support the paper's
full Appendix A sensitivity split (driver-caused vs. car-caused), but
that's not what's implemented yet — deferred for now.

**Currently implemented (cell 2):** a simple boolean, `DNF = Status !=
"running"`. This gives finishers-only vs. all-results (paper's variants 1
and 2) but collapses `accident` together with mechanical causes
(`engine`, `brakes`, `suspension`, etc.) into one bucket.

**Deferred:** the driver-caused/car-caused split (paper's variants 3 and
4). When picked back up, derive the boolean from a categorical
`dnf_cause` column instead of the other way around, so the finer split
is available without redoing cell 2. Some `Status` values will be
genuinely ambiguous about fault (their examples: "Excluded," "Technical,"
"Damage") — decide explicitly how those are handled rather than letting
it default silently. Full `Status` value counts (2016-2021, from
`results["Status"].value_counts()`): running 7272, accident 795, engine
125, electrical 28, suspension 26, brakes 20, transmission 19, rear gear
17, DVP 17, rear end 12, handling 11, steering 10, overheating 9, fuel
pump 8, vibration 7, clutch 7, parked 4, axle 4, too slow 4, oil pump 3,
oil leak 3, battery 3, oil cooler 2, front hub 2, fatigue 2, track bar 2,
driveshaft 2, power 2, rear hub 2, drive shaft 1, drivetrain 1, wheel hub
1, radiator 1, hub 1, disqualified 1, fuel pressure 1, tire 1.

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
- `export_data.R` — standalone script that pulls Cup Series results from
  `nascaR.data` and writes `data/raw/cup_2016_2021_results.csv`. Run this
  before the notebook; see "Data source" above for why it's not inline.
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
