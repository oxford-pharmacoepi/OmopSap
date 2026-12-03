# Cohorts and inclusion criteria

``` r

library(OmopSap)
library(omopgenerics)
```

A cohort has a unique name, exactly one base cohort definition, and zero
or more inclusion criteria. The base defines the initial population;
criteria describe restrictions applied afterwards, in their supplied
order. These are specifications stored in the SAP: creating them does
not require a database or generate cohort records.

See [Create a SAP
programmatically](https://oxford-pharmacoepi.github.io/shinySAP/articles/getting-started.md)
for the complete workflow and
[Codelists](https://oxford-pharmacoepi.github.io/shinySAP/articles/codelists.md)
for defining the concepts referenced by concept cohorts.

## Create a cohort

[`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
creates a collection containing one named cohort. Combine collections
with [`c()`](https://rdrr.io/r/base/c.html); cohort names must be unique
within the SAP.

``` r

population <- createSapCohort(
  cohortName = "population",
  cohortType = "denominator",
  cohortDateRange = as.Date(c("2020-01-01", "2025-12-31")),
  ageGroup = list(c(18, 64), c(65, 150)),
  daysPriorObservation = 365
)
population
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • population: denominator, 0 inclusion criteria
```

Arguments supplied through `...` depend on `cohortType`. Omitted
arguments receive their documented defaults; `Required` in the tables
below means that you must supply a value. Camel case and snake case
parameter names are accepted, so `daysPriorObservation` and
`days_prior_observation` are equivalent. Stored fields use snake case.

## Base cohort types

Discover the available types and their arguments in the console:

``` r

sapTypeInfo("cohort")
#> ── Cohort Types [schema version: 0.1.0] ───────────────────────────────────────
#> • denominator: Denominator
#> • target_denominator: Target denominator
#> • concept: Concept cohort
#> • death: Death cohort
#> ℹ Supply a type to see its arguments, e.g. `sapTypeInfo("cohort",
#>   "denominator")`.
sapTypeInfo("cohort", "concept")
#> ── Cohort Types = concept [schema version: 0.1.0] ─────────────────────────────
#> createSapCohort(cohortName, cohortType = "concept", inclusions = list(), ...)
#> 
#> • conceptSet [codelist_name] -Required-
#>   Name of a codelist in the SAP.
#> • exit [cohort_exit] = "event_end_date"
#>   Exit date: `event_end_date` or `event_start_date`.
#> • overlap [cohort_overlap] = "merge"
#>   Handle overlapping entries: `merge` or `extend`.
#> • useRecordsBeforeObservation [logical1] = FALSE
#>   Include records before observation starts.
```

### Denominator

Use `"denominator"` to describe a population using calendar dates, age,
sex, prior observation, and time at risk. All its additional arguments
have defaults.

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| cohortDateRange | date_range | as.Date(c(NA, NA)) | Dates included; `NA` leaves a bound open. |
| timeAtRisk | interval | c(0, Inf) | Time at risk, in days. |
| ageGroup | intervals | list(c(0, 150)) | Age bands in years. |
| sex | sex | “Both” | Sexes to include: `Both`, `Male`, `Female`. |
| daysPriorObservation | positive_integer | 0 | Minimum prior observation days. |
| requirementInteractions | logical1 | TRUE | Generate all combinations of requirements. |

Common input types include:

- A `date_range` is a vector of two ordered dates, supplied as `Date`
  values or ISO date strings such as `c("2020-01-01", "2025-12-31")`.
  Use `as.Date(c(NA, NA))` for open bounds, or leave one bound as `NA`.
- An `interval` contains two ordered numbers, for example `c(0, Inf)`.
- `intervals` is a list of such vectors, for example
  `list(c(18, 64), c(65, 150))`.
- `sex` accepts a subset of `c("Both", "Male", "Female")`.
- `positive_integer` is one non-negative whole number, including zero or
  `Inf`.
- `logical1` is a single `TRUE` or `FALSE`.

### Target denominator

Use `"target_denominator"` when the denominator is defined relative to
another cohort. `targetCohort` is the name of that cohort in the SAP.

``` r

targetPopulation <- createSapCohort(
  cohortName = "target_population",
  cohortType = "target_denominator",
  targetCohort = "acetaminophen_users",
  daysPriorObservation = 365,
  requirementsAtEntry = TRUE
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| targetCohort | cohort_name | Required | Name of a cohort in the SAP. |
| cohortDateRange | date_range | as.Date(c(NA, NA)) | Dates included; `NA` leaves a bound open. |
| timeAtRisk | interval | c(0, Inf) | Time at risk, in days. |
| ageGroup | intervals | list(c(0, 150)) | Age bands in years. |
| sex | sex | “Both” | Sexes to include: `Both`, `Male`, `Female`. |
| daysPriorObservation | positive_integer | 0 | Minimum prior observation days. |
| requirementsAtEntry | logical1 | FALSE | Apply requirements at cohort entry. |
| requirementInteractions | logical1 | TRUE | Generate all combinations of requirements. |

### Concept cohort

Use `"concept"` for a cohort defined by a codelist. `conceptSet` is the
codelist’s name in the SAP, rather than the codelist object itself.

``` r

users <- createSapCohort(
  cohortName = "acetaminophen_users",
  cohortType = "concept",
  conceptSet = "acetaminophen",
  exit = "event_end_date",
  overlap = "merge"
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| conceptSet | codelist_name | Required | Name of a codelist in the SAP. |
| exit | cohort_exit | “event_end_date” | Exit date: `event_end_date` or `event_start_date`. |
| overlap | cohort_overlap | “merge” | Handle overlapping entries: `merge` or `extend`. |
| useRecordsBeforeObservation | logical1 | FALSE | Include records before observation starts. |

The constructor checks that `conceptSet` is a single string. Once the
components are assembled,
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
checks that a codelist with that name exists. The same distinction
applies to the `targetCohort` reference above.

### Death cohort

`"death"` has no additional base parameters. You can still add inclusion
criteria to it.

``` r

deaths <- createSapCohort("deaths", "death")
```

## Add ordered inclusion criteria

Use
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
to create one criterion and [`c()`](https://rdrr.io/r/base/c.html) to
combine criteria. Supply the collection to `inclusions` when creating a
cohort.

``` r

inclusions <- c(
  createSapCohortInclusion("require_age", ageRange = c(18, 150)),
  createSapCohortInclusion("require_sex", sex = "Female")
)

users <- createSapCohort(
  cohortName = "acetaminophen_users",
  cohortType = "concept",
  conceptSet = "acetaminophen",
  inclusions = inclusions
)
users
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • acetaminophen_users: concept, 2 inclusion criteria
```

Inclusion criteria are identified by their positions, starting at one.
In this example, the age requirement is criterion 1 and the sex
requirement is criterion 2. Their order is preserved; criteria do not
have separate names.

### Require age

`ageRange` is required. `indexDate` defaults to `"cohort_start_date"`,
and `atFirst` defaults to `FALSE`.

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| ageRange | interval | Required | Age range in years. |
| indexDate | character1 | “cohort_start_date” | Date column used to calculate age. |
| atFirst | logical1 | FALSE | Apply only at each subject’s first cohort entry. |

### Require sex

Supply exactly one of `"Male"` or `"Female"`.

| Argument | Input type | Default  | Description                        |
|:---------|:-----------|:---------|:-----------------------------------|
| sex      | sex1       | Required | Sex to retain: `Male` or `Female`. |

The same information is available interactively with
`sapTypeInfo("cohort_inclusion", "require_age")` and
`sapTypeInfo("cohort_inclusion", "require_sex")`.

## Assemble and edit cohorts in a SAP

Here all referenced cohorts and codelists are defined before the SAP is
checked.

``` r

codelists <- newCodelist(list(
  acetaminophen = c(1125315L, 1127078L, 1127433L, 19133768L, 40162522L)
))

sap <- createSap(
  study = createSapStudy("EUPAS00000000"),
  codelists = codelists,
  cohorts = c(population, targetPopulation, users, deaths)
)
names(sap$cohorts)
#> [1] "acetaminophen_users" "deaths"              "population"         
#> [4] "target_population"
```

Collections are sorted by cohort name.
[`appendCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
rejects duplicate names,
[`updateCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
edits an existing name, and
[`removeCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
removes one or more names.

``` r

sap <- sap |>
  updateCohort("population", daysPriorObservation = 0) |>
  appendCohort(createSapCohort("all_people", "denominator")) |>
  removeCohort("all_people")

sap$cohorts$population$base_cohort
#> $cohort_type
#> [1] "denominator"
#> 
#> $cohort_date_range
#> [1] "2020-01-01" "2025-12-31"
#> 
#> $time_at_risk
#> [1]   0 Inf
#> 
#> $age_group
#> $age_group[[1]]
#> [1] 18 64
#> 
#> $age_group[[2]]
#> [1]  65 150
#> 
#> 
#> $sex
#> [1] "Both"
#> 
#> $days_prior_observation
#> [1] 0
#> 
#> $requirement_interactions
#> [1] TRUE
```

An update retains unspecified parameters and the existing inclusion
criteria. Changing `cohortType` replaces the base parameters with those
for the new type; supply its required arguments in the same call. To
replace all criteria at once, use
`updateCohort(sap, "acetaminophen_users", inclusions = inclusions)`.

Use positions to edit individual criteria:

``` r

sap <- sap |>
  updateCohortInclusion("acetaminophen_users", 1, ageRange = c(40, 150)) |>
  appendCohortInclusion(
    "deaths",
    createSapCohortInclusion("require_age", ageRange = c(18, 150))
  ) |>
  removeCohortInclusion("acetaminophen_users", 2)

sap$cohorts$acetaminophen_users$inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> • 1. require_age
```

Appending adds criteria at the end. Removing criteria preserves the
order of those remaining and renumbers their positions consecutively
from one. Changing `inclusionType` in
[`updateCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCohortInclusion.md)
discards that criterion’s old parameters; supply the new type’s required
arguments in the same call.

Editing functions validate individual inputs and default to
`validation = "none"` for checks between components. Check the complete
SAP after editing, or request `validation = "error"` in the final
editing call.

``` r

problems <- checkSap(sap, validation = "silent")
problems
#> # A tibble: 0 × 2
#> # ℹ 2 variables: path <chr>, message <chr>
```

## Construct from existing lists

For specifications already held in lists, use
[`newSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
and
[`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md).
They apply the same validation and defaults as the convenience
constructors.

``` r

newSapCohort(list(
  adults = list(
    base_cohort = list(cohort_type = "denominator"),
    inclusions = list(
      list(inclusion_type = "require_age", age_range = c(18, 150))
    )
  )
))
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • adults: denominator, 1 inclusion criteria
```

Cohorts can then be referenced by name in
[analyses](https://oxford-pharmacoepi.github.io/shinySAP/articles/analyses.md).
