# Create and edit SAP cohorts

Create named cohorts from a base cohort type and optional ordered
inclusion criteria, or edit the cohorts stored in a SAP. The base type
determines which additional arguments are accepted by
`createSapCohort()` and `updateCohort()`.

Use `sapTypeInfo("cohort")` to list available types and
`sapTypeInfo("cohort", "concept")` to see a type's arguments, accepted
inputs, and defaults. The same information is listed below. Arguments
without a default are required; omitted arguments with defaults use
those values.

## Usage

``` r
newSapCohort(x, sapSchemaVersion = currentSapSchemaVersion())

createSapCohort(cohortName, cohortType, inclusions = list(), ...)

updateCohort(sap, cohortName, ..., validation = "none")

appendCohort(sap, cohorts, validation = "none")

removeCohort(sap, cohortName, validation = "none")
```

## Arguments

- x:

  A named list of cohorts or an `omop_sap_cohort` collection. Each
  cohort contains `base_cohort` and `inclusions`. The collection names
  are the cohort names and must be unique. Missing inclusions default to
  an empty list.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

- cohortName:

  A cohort name, supplied as a single non-empty string. `removeCohort()`
  also accepts a character vector of names. Names identify entries in
  `sap$cohorts` and must be unique within a SAP.

- cohortType:

  Base cohort type, it can be either of: "denominator",
  "target_denominator", "concept", "death".

- inclusions:

  An ordered `omop_sap_cohort_inclusion` collection created with
  [`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
  or
  [`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md).
  It may be empty or contain multiple criteria. Their supplied order is
  preserved.

- ...:

  Named base cohort parameters in camel case or snake case. Omitted
  parameters use the defaults shown below. Updates retain unspecified
  parameters. Changing `cohortType` discards the previous base
  parameters; supply all parameters required by the new type. Updates
  can also replace `inclusions`.

- sap:

  An `omop_sap` object.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

- cohorts:

  A named `omop_sap_cohort` collection created with `createSapCohort()`
  or `newSapCohort()`. Names must be unique within the collection. Each
  cohort contains one base cohort and ordered inclusion criteria.

## Value

Constructors return an `omop_sap_cohort` collection. Update, append, and
remove return the updated `omop_sap` object.

## Details

Base parameters and their defaults are defined in `base_cohort.csv`.
Parameters marked as required must be supplied. Stored parameter names
use snake case.

Cohorts are sorted by name. Append rejects duplicate names; update edits
an existing cohort. Removal reports unknown names and skips them.
Inclusion order is preserved.

`createSapCohort()` and the `inclusions` argument supplied to
`updateCohort()` also accept raw inclusion lists handled by
[`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md).

### `denominator`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `cohortDateRange` | `date_range` | `as.Date(c(NA, NA))` | Dates included; `NA` leaves a bound open. |
| `timeAtRisk` | `interval` | `c(0, Inf)` | Time at risk, in days. |
| `ageGroup` | `intervals` | `list(c(0, 150))` | Age bands in years. |
| `sex` | `sex` | `"Both"` | Sexes to include: `Both`, `Male`, `Female`. |
| `daysPriorObservation` | `positive_integer` | `0` | Minimum prior observation days. |
| `requirementInteractions` | `logical1` | `TRUE` | Generate all combinations of requirements. |

### `target_denominator`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `targetCohort` | `cohort_name` | Required | Name of a cohort in the SAP. |
| `cohortDateRange` | `date_range` | `as.Date(c(NA, NA))` | Dates included; `NA` leaves a bound open. |
| `timeAtRisk` | `interval` | `c(0, Inf)` | Time at risk, in days. |
| `ageGroup` | `intervals` | `list(c(0, 150))` | Age bands in years. |
| `sex` | `sex` | `"Both"` | Sexes to include: `Both`, `Male`, `Female`. |
| `daysPriorObservation` | `positive_integer` | `0` | Minimum prior observation days. |
| `requirementsAtEntry` | `logical1` | `FALSE` | Apply requirements at cohort entry. |
| `requirementInteractions` | `logical1` | `TRUE` | Generate all combinations of requirements. |

### `concept`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `conceptSet` | `codelist_name` | Required | Name of a codelist in the SAP. |
| `exit` | `cohort_exit` | `"event_end_date"` | Exit date: `event_end_date` or `event_start_date`. |
| `overlap` | `cohort_overlap` | `"merge"` | Handle overlapping entries: `merge` or `extend`. |
| `useRecordsBeforeObservation` | `logical1` | `FALSE` | Include records before observation starts. |

### `death`

No additional parameters.

## Examples

``` r
library(OmopSap)

# create a denominator using the default parameters
createSapCohort("all_people", "denominator")
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • all_people: denominator, 0 inclusion criteria

population <- createSapCohort(
  cohortName = "population",
  cohortType = "denominator",
  cohortDateRange = as.Date(c("2020-01-01", "2025-12-31")),
  ageGroup = list(c(18, 64), c(65, Inf)),
  daysPriorObservation = 365
)
population
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • population: denominator, 0 inclusion criteria

sap <- createSap(createSapStudy("EUPAS00000000"), cohorts = population)
#> ✔ No problems detected in SAP.
sap <- sap |>
  appendCohort(createSapCohort("deaths", "death")) |>
  updateCohort("population", daysPriorObservation = 0) |>
  removeCohort("deaths")
sap$cohorts
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • population: denominator, 0 inclusion criteria
```
