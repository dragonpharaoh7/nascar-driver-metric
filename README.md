# NASCAR Driver Metric

Equipment-adjusted NASCAR Cup Series driver skill metric, Gen 6 era (2016-2021).

## Approach

- **v1 (this notebook):** race-by-race Plackett-Luce ratings via `openskill`, one
  rating per driver, updated sequentially across the season/era. Fast baseline,
  no explicit driver/team decomposition.
- **v2 (planned):** Bayesian multilevel rank-ordered logit model (driver +
  driver-season + team + team-season random effects), modeled on van Kesteren &
  Bergkamp (2023), "Bayesian Analysis of Formula One Race Results: Disentangling
  Driver Skill and Constructor Advantage," JQAS 19(4). This is the model that can
  actually separate driver skill from equipment.

## Scope

- Series: NASCAR Cup Series
- Era: Gen 6, post-charter (2016-2021)
- Data: `nascar-api` (NASCAR's CF content feed) for race results; team/charter
  assignment resolved manually where the feed is ambiguous.

## Setup

```bash
pip install -r requirements.txt
```

## Notebook

`nascar_driver_metric.ipynb` — data pull, openskill baseline, sensitivity checks
(finishers-only vs. all-results, 2020-included vs. excluded).
