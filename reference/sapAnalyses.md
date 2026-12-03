# Create and edit SAP analyses

Create named analyses or edit the analyses stored in a SAP. The analysis
type determines which additional arguments are accepted by
`createSapAnalysis()` and `updateAnalysis()`.

Use `sapTypeInfo("analysis")` to list available types. Supply a type as
its second argument to see the arguments, accepted inputs, and defaults
for that analysis. The same information is listed below. Arguments
without a default are required; omitted arguments with defaults use
those values.

## Usage

``` r
newSapAnalysis(x, sapSchemaVersion = currentSapSchemaVersion())

createSapAnalysis(
  analysisName,
  analysisType,
  dataSourceName = character(),
  ...
)

updateAnalysis(sap, analysisName, ..., validation = "none")

appendAnalysis(sap, analyses, validation = "none")

removeAnalysis(sap, analysisName, validation = "none")
```

## Arguments

- x:

  A named list of analyses or an `omop_sap_analysis` collection. Each
  analysis contains `analysis_type`, `data_source_name`, and the
  parameters declared for its type. Missing `data_source_name` defaults
  to [`character()`](https://rdrr.io/r/base/character.html), meaning all
  data sources. The collection names are the analysis names and must be
  unique.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

- analysisName:

  An analysis name, supplied as a single non-empty string.
  `removeAnalysis()` also accepts a character vector of names. Names
  identify entries in `sap$analyses` and must be unique within a SAP.

- analysisType:

  Analysis type, one of: "incidence", "point_prevalence",
  "period_prevalence", "single_event_survival",
  "competing_risk_survival".

- dataSourceName:

  A character vector of unique, non-empty data source acronyms. Use
  [`character()`](https://rdrr.io/r/base/character.html) to select all
  data sources.

- ...:

  Named analysis parameters in camel case or snake case. Omitted
  parameters use the defaults shown below. Updates retain unspecified
  parameters. Changing `analysisType` discards the previous parameters;
  supply all parameters required by the new type. Updates can also
  change `dataSourceName`, which is retained when changing type unless
  supplied.

- sap:

  An `omop_sap` object.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

- analyses:

  A named `omop_sap_analysis` collection created with
  `createSapAnalysis()` or `newSapAnalysis()`. Names must be unique
  within the collection.

## Value

Constructors return an `omop_sap_analysis` collection. Update, append,
and remove return the updated `omop_sap` object.

## Details

Analysis parameters and their defaults are defined in `analysis.csv`.
Parameters marked as required must be supplied. Stored parameter names
use snake case. Cohort parameters accept one or more unique names of
cohorts in the SAP.
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
checks reference consistency after components are assembled.

Analyses are sorted by name. Append rejects duplicate names; update
edits an existing analysis. Removal reports unknown names and skips
them.

### `incidence`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `denominatorCohortName` | `cohort_names` | Required | Names of denominator cohorts in the SAP. |
| `outcomeCohortName` | `cohort_names` | `NULL` | Names of outcome cohorts in the SAP. |
| `censorCohortName` | `cohort_names` | `NULL` | Names of censoring cohorts in the SAP. |
| `interval` | `time_interval` | `NULL` | Calendar interval used to report estimates. |
| `completeDatabaseIntervals` | `logical1` | `TRUE` | Keep only complete database intervals. |
| `washout` | `integer` | `NULL` | Prior outcome-free days required. |
| `repeatedEvents` | `logical1` | `FALSE` | Allow repeated outcome events. |
| `strata` | `strata` | [`list()`](https://rdrr.io/r/base/list.html) | Groups of columns used to stratify estimates. |
| `includeOverallStrata` | `logical1` | `TRUE` | Include estimates for the overall population. |

### `point_prevalence`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `denominatorCohortName` | `cohort_names` | Required | Names of denominator cohorts in the SAP. |
| `outcomeCohortName` | `cohort_names` | `NULL` | Names of outcome cohorts in the SAP. |
| `interval` | `prevalence_interval` | `NULL` | Calendar interval used to report estimates. |
| `timePoint` | `time_point` | `NULL` | Time point within each prevalence interval. |
| `strata` | `strata` | [`list()`](https://rdrr.io/r/base/list.html) | Groups of columns used to stratify estimates. |
| `includeOverallStrata` | `logical1` | `TRUE` | Include estimates for the overall population. |

### `period_prevalence`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `denominatorCohortName` | `cohort_names` | Required | Names of denominator cohorts in the SAP. |
| `outcomeCohortName` | `cohort_names` | `NULL` | Names of outcome cohorts in the SAP. |
| `interval` | `time_interval` | `NULL` | Calendar interval used to report estimates. |
| `completeDatabaseIntervals` | `logical1` | `TRUE` | Keep only complete database intervals. |
| `fullContribution` | `logical1` | `FALSE` | Require observation throughout the interval. |
| `level` | `level` | `"person"` | Estimate prevalence at person or record level. |
| `strata` | `strata` | [`list()`](https://rdrr.io/r/base/list.html) | Groups of columns used to stratify estimates. |
| `includeOverallStrata` | `logical1` | `TRUE` | Include estimates for the overall population. |

### `single_event_survival`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `targetCohortName` | `cohort_names` | Required | Names of target cohorts in the SAP. |
| `outcomeCohortName` | `cohort_names` | Required | Names of outcome cohorts in the SAP. |
| `outcomeDateVariable` | `character1` | `"cohort_start_date"` | Outcome cohort column containing the event date. |
| `outcomeWashout` | `integer` | `NULL` | Prior outcome-free days required. |
| `censorOnCohortExit` | `logical1` | `FALSE` | End follow-up when the target cohort ends. |
| `censorOnDate` | `date` | `NULL` | Date at which to end follow-up. |
| `followUpDays` | `integer` | `NULL` | Maximum follow-up duration in days. |
| `strata` | `strata` | [`list()`](https://rdrr.io/r/base/list.html) | Groups of columns used to stratify estimates. |
| `eventGap` | `integer` | `30` | Days between reported event counts. |
| `estimateGap` | `integer` | `1` | Days between reported survival estimates. |
| `restrictedMeanFollowUp` | `integer` | `NULL` | Follow-up limit for restricted mean survival. |
| `minimumSurvivalDays` | `integer` | `1` | Minimum survival duration in days. |

### `competing_risk_survival`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `targetCohortName` | `cohort_names` | Required | Names of target cohorts in the SAP. |
| `outcomeCohortName` | `cohort_names` | Required | Names of outcome cohorts in the SAP. |
| `competingOutcomeCohortName` | `cohort_names` | Required | Names of competing outcome cohorts in the SAP. |
| `outcomeDateVariable` | `character1` | `"cohort_start_date"` | Outcome cohort column containing the event date. |
| `competingOutcomeDateVariable` | `character1` | `"cohort_start_date"` | Competing outcome column containing the event date. |
| `outcomeWashout` | `integer` | `NULL` | Prior outcome-free days required. |
| `competingOutcomeWashout` | `integer` | `NULL` | Prior competing-outcome-free days required. |
| `censorOnCohortExit` | `logical1` | `FALSE` | End follow-up when the target cohort ends. |
| `censorOnDate` | `date` | `NULL` | Date at which to end follow-up. |
| `weight` | `character1` | `NULL` | Column containing observation weights. |
| `followUpDays` | `integer` | `NULL` | Maximum follow-up duration in days. |
| `strata` | `strata` | [`list()`](https://rdrr.io/r/base/list.html) | Groups of columns used to stratify estimates. |
| `eventGap` | `integer` | `30` | Days between reported event counts. |
| `estimateGap` | `integer` | `1` | Days between reported survival estimates. |
| `restrictedMeanFollowUp` | `integer` | `NULL` | Follow-up limit for restricted mean survival. |
| `minimumSurvivalDays` | `integer` | `1` | Minimum survival duration in days. |

## Examples

``` r
library(OmopSap)

incidence <- createSapAnalysis(
  analysisName = "incidence",
  analysisType = "incidence",
  denominatorCohortName = "population",
  outcomeCohortName = "cases"
)
incidence
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • incidence: incidence

cohorts <- c(
  createSapCohort("population", "denominator"),
  createSapCohort("cases", "death")
)
sap <- createSap(
  createSapStudy("EUPAS00000000"), cohorts = cohorts, analyses = incidence
)
#> ✔ No problems detected in SAP.
sap <- sap |>
  updateAnalysis("incidence", interval = "months") |>
  appendAnalysis(createSapAnalysis(
    analysisName = "prevalence",
    analysisType = "point_prevalence",
    denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )) |>
  removeAnalysis("prevalence")
sap$analyses
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • incidence: incidence
```
