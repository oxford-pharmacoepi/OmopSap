# Analyses

``` r

library(OmopSap)
library(omopgenerics)
```

An analysis has a unique name, an analysis type, a selection of data
sources, and parameters for that type. It refers to
[cohorts](https://oxford-pharmacoepi.github.io/shinySAP/articles/cohorts.md)
by their names in the SAP. This vignette describes how to record those
specifications; constructing a SAP does not run the analyses or require
a database.

See [Create a SAP
programmatically](https://oxford-pharmacoepi.github.io/shinySAP/articles/getting-started.md)
for assembling and exporting a complete SAP.

## Discover analysis types

Use
[`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
to list types and inspect their arguments, accepted inputs, and
defaults:

``` r

sapTypeInfo("analysis")
#> ── Analysis Types [schema version: 0.1.0] ─────────────────────────────────────
#> • incidence: Incidence
#> • point_prevalence: Point prevalence
#> • period_prevalence: Period prevalence
#> • single_event_survival: Single event survival
#> • competing_risk_survival: Competing risk survival
#> ℹ Supply a type to see its arguments, e.g. `sapTypeInfo("analysis",
#>   "incidence")`.
sapTypeInfo("analysis", "incidence")
#> ── Analysis Types = incidence [schema version: 0.1.0] ─────────────────────────
#> createSapAnalysis(analysisName, analysisType = "incidence", dataSourceName = character(), ...)
#> 
#> • denominatorCohortName [cohort_names] -Required-
#>   Names of denominator cohorts in the SAP.
#> • outcomeCohortName [cohort_names] = NULL
#>   Names of outcome cohorts in the SAP.
#> • censorCohortName [cohort_names] = NULL
#>   Names of censoring cohorts in the SAP.
#> • interval [time_interval] = NULL
#>   Calendar interval used to report estimates.
#> • completeDatabaseIntervals [logical1] = TRUE
#>   Keep only complete database intervals.
#> • washout [integer] = NULL
#>   Prior outcome-free days required.
#> • repeatedEvents [logical1] = FALSE
#>   Allow repeated outcome events.
#> • strata [strata] = list()
#>   Groups of columns used to stratify estimates.
#> • includeOverallStrata [logical1] = TRUE
#>   Include estimates for the overall population.
```

[`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
creates a collection containing one analysis. The name identifies the
analysis for subsequent editing and must be unique within the SAP.
Combine multiple analyses with [`c()`](https://rdrr.io/r/base/c.html).

``` r

incidence <- createSapAnalysis(
  analysisName = "treatment_initiation",
  analysisType = "incidence",
  denominatorCohortName = "population",
  outcomeCohortName = "acetaminophen_users",
  interval = "years",
  washout = 365
)
incidence
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • treatment_initiation: incidence
```

The cohort names can be specified before the cohorts have been created.
Constructors validate the parameter values;
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
checks that the references exist once the components are assembled.

## Common arguments and input types

All analysis types accept these constructor arguments:

| Argument | Meaning |
|----|----|
| `analysisName` | A single non-empty name, unique within `sap$analyses`. |
| `analysisType` | One of the types described below. |
| `dataSourceName` | Unique data source acronyms; [`character()`](https://rdrr.io/r/base/character.html) selects all sources. |
| `...` | Parameters for the selected analysis type. |

`dataSourceName` refers to an acronym such as `"ED"`, rather than a
source’s full descriptive name. See [Data
sources](https://oxford-pharmacoepi.github.io/shinySAP/articles/data-sources.md).
It defaults to [`character()`](https://rdrr.io/r/base/character.html),
so the example above applies to all sources in the SAP.

The parameter tables below list every type-specific argument. `Required`
means you must supply a value; other arguments receive their displayed
defaults. `NULL` is an actual default value, distinct from a required
argument. Camel case and snake case parameter names are accepted; stored
fields use snake case.

These input types recur across the tables:

| Input type | Accepted value |
|----|----|
| `cohort_names` | One or more unique, non-empty names of cohorts in the SAP. |
| `character1` | A single character string. |
| `logical1` | A single `TRUE` or `FALSE`. |
| `integer` | A single whole number; `Inf` is allowed. |
| `date` | A single `Date` or ISO date string, for example `as.Date("2025-12-31")`. |
| `strata` | A list of non-empty character vectors naming grouping columns, for example `list("sex", c("sex", "age_group"))`. |
| `time_interval` | `"weeks"`, `"months"`, `"quarters"`, `"years"`, or `"overall"`. |
| `prevalence_interval` | `"weeks"`, `"months"`, `"quarters"`, or `"years"`. |
| `time_point` | `"start"`, `"middle"`, or `"end"`. |
| `level` | `"person"` or `"record"`. |

Parameters whose default is `NULL` accept `NULL`. Other defaults do not
imply that `NULL` is accepted. Column names such as those in `strata`
are stored as supplied; they are not resolved against a database while
constructing the SAP.

## Incidence

Specify one or more denominator cohorts. Outcome and censoring cohorts
are optional; if supplied, their values must be cohort names in the SAP.

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| denominatorCohortName | cohort_names | Required | Names of denominator cohorts in the SAP. |
| outcomeCohortName | cohort_names | NULL | Names of outcome cohorts in the SAP. |
| censorCohortName | cohort_names | NULL | Names of censoring cohorts in the SAP. |
| interval | time_interval | NULL | Calendar interval used to report estimates. |
| completeDatabaseIntervals | logical1 | TRUE | Keep only complete database intervals. |
| washout | integer | NULL | Prior outcome-free days required. |
| repeatedEvents | logical1 | FALSE | Allow repeated outcome events. |
| strata | strata | list() | Groups of columns used to stratify estimates. |
| includeOverallStrata | logical1 | TRUE | Include estimates for the overall population. |

For example,
`denominatorCohortName = c("population", "older_population")` records
multiple denominator cohorts in one analysis specification. The same
vector syntax is available for other parameters with input type
`cohort_names`.

## Point prevalence

Point prevalence has a `timePoint` parameter for selecting the point
within each calendar interval.

``` r

point <- createSapAnalysis(
  analysisName = "point_use",
  analysisType = "point_prevalence",
  denominatorCohortName = "population",
  outcomeCohortName = "acetaminophen_users",
  interval = "years",
  timePoint = "start"
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| denominatorCohortName | cohort_names | Required | Names of denominator cohorts in the SAP. |
| outcomeCohortName | cohort_names | NULL | Names of outcome cohorts in the SAP. |
| interval | prevalence_interval | NULL | Calendar interval used to report estimates. |
| timePoint | time_point | NULL | Time point within each prevalence interval. |
| strata | strata | list() | Groups of columns used to stratify estimates. |
| includeOverallStrata | logical1 | TRUE | Include estimates for the overall population. |

## Period prevalence

Period prevalence includes options for complete database intervals, full
contribution, and person or record level estimates.

``` r

period <- createSapAnalysis(
  analysisName = "period_use",
  analysisType = "period_prevalence",
  denominatorCohortName = "population",
  outcomeCohortName = "acetaminophen_users",
  interval = "years",
  fullContribution = TRUE,
  level = "person"
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| denominatorCohortName | cohort_names | Required | Names of denominator cohorts in the SAP. |
| outcomeCohortName | cohort_names | NULL | Names of outcome cohorts in the SAP. |
| interval | time_interval | NULL | Calendar interval used to report estimates. |
| completeDatabaseIntervals | logical1 | TRUE | Keep only complete database intervals. |
| fullContribution | logical1 | FALSE | Require observation throughout the interval. |
| level | level | “person” | Estimate prevalence at person or record level. |
| strata | strata | list() | Groups of columns used to stratify estimates. |
| includeOverallStrata | logical1 | TRUE | Include estimates for the overall population. |

## Single event survival

Both target and outcome cohort names are required. Follow-up and
censoring parameters describe when follow-up ends.

``` r

survival <- createSapAnalysis(
  analysisName = "mortality",
  analysisType = "single_event_survival",
  targetCohortName = "acetaminophen_users",
  outcomeCohortName = "deaths",
  followUpDays = 365,
  censorOnDate = as.Date("2025-12-31")
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| targetCohortName | cohort_names | Required | Names of target cohorts in the SAP. |
| outcomeCohortName | cohort_names | Required | Names of outcome cohorts in the SAP. |
| outcomeDateVariable | character1 | “cohort_start_date” | Outcome cohort column containing the event date. |
| outcomeWashout | integer | NULL | Prior outcome-free days required. |
| censorOnCohortExit | logical1 | FALSE | End follow-up when the target cohort ends. |
| censorOnDate | date | NULL | Date at which to end follow-up. |
| followUpDays | integer | NULL | Maximum follow-up duration in days. |
| strata | strata | list() | Groups of columns used to stratify estimates. |
| eventGap | integer | 30 | Days between reported event counts. |
| estimateGap | integer | 1 | Days between reported survival estimates. |
| restrictedMeanFollowUp | integer | NULL | Follow-up limit for restricted mean survival. |
| minimumSurvivalDays | integer | 1 | Minimum survival duration in days. |

## Competing risk survival

This type additionally requires `competingOutcomeCohortName`. The
example records time to treatment initiation with death as the competing
outcome.

``` r

competing <- createSapAnalysis(
  analysisName = "initiation_before_death",
  analysisType = "competing_risk_survival",
  targetCohortName = "population",
  outcomeCohortName = "acetaminophen_users",
  competingOutcomeCohortName = "deaths",
  followUpDays = 365
)
```

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| targetCohortName | cohort_names | Required | Names of target cohorts in the SAP. |
| outcomeCohortName | cohort_names | Required | Names of outcome cohorts in the SAP. |
| competingOutcomeCohortName | cohort_names | Required | Names of competing outcome cohorts in the SAP. |
| outcomeDateVariable | character1 | “cohort_start_date” | Outcome cohort column containing the event date. |
| competingOutcomeDateVariable | character1 | “cohort_start_date” | Competing outcome column containing the event date. |
| outcomeWashout | integer | NULL | Prior outcome-free days required. |
| competingOutcomeWashout | integer | NULL | Prior competing-outcome-free days required. |
| censorOnCohortExit | logical1 | FALSE | End follow-up when the target cohort ends. |
| censorOnDate | date | NULL | Date at which to end follow-up. |
| weight | character1 | NULL | Column containing observation weights. |
| followUpDays | integer | NULL | Maximum follow-up duration in days. |
| strata | strata | list() | Groups of columns used to stratify estimates. |
| eventGap | integer | 30 | Days between reported event counts. |
| estimateGap | integer | 1 | Days between reported survival estimates. |
| restrictedMeanFollowUp | integer | NULL | Follow-up limit for restricted mean survival. |
| minimumSurvivalDays | integer | 1 | Minimum survival duration in days. |

## Assemble analyses in a SAP

The following SAP defines the codelist and cohorts used by the five
analysis specifications above. All examples run without accessing
patient data.

``` r

cohorts <- c(
  createSapCohort("population", "denominator"),
  createSapCohort(
    "acetaminophen_users", "concept", conceptSet = "acetaminophen"
  ),
  createSapCohort("deaths", "death")
)

sap <- createSap(
  study = createSapStudy("EUPAS00000000"),
  dataSources = c(
    createSapDataSource("Example primary care data", "ED"),
    createSapDataSource("Example hospital data", "HD")
  ),
  codelists = newCodelist(list(
    acetaminophen = c(1125315L, 1127078L, 1127433L, 19133768L, 40162522L)
  )),
  cohorts = cohorts,
  analyses = c(incidence, point, period, survival, competing)
)
#> ✔ No problems detected in SAP.
sap$analyses
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • initiation_before_death: competing_risk_survival
#> • mortality: single_event_survival
#> • period_use: period_prevalence
#> • point_use: point_prevalence
#> • treatment_initiation: incidence
```

Analyses are sorted by name. To select one source, edit `dataSourceName`
using its acronym. All unspecified parameters are retained.

``` r

sap <- sap |>
  updateAnalysis("treatment_initiation", dataSourceName = "ED", washout = 730)

sap$analyses$treatment_initiation$data_source_name
#> [1] "ED"
```

## Add, change, and remove analyses

[`appendAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
adds analyses created with
[`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
or
[`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md).
Duplicate names are rejected; use
[`updateAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
to change an existing entry.

``` r

sap <- sap |>
  appendAnalysis(createSapAnalysis(
    "monthly_use", "point_prevalence",
    denominatorCohortName = "population",
    outcomeCohortName = "acetaminophen_users",
    interval = "months", timePoint = "middle"
  )) |>
  updateAnalysis("monthly_use", timePoint = "end") |>
  removeAnalysis("monthly_use")
```

Changing `analysisType` discards the previous type-specific parameters.
Supply the required parameters for the new type in that same call. The
data source selection is retained unless you change it explicitly.

``` r

sap <- sap |>
  updateAnalysis(
    "point_use",
    analysisType = "period_prevalence",
    denominatorCohortName = "population",
    outcomeCohortName = "acetaminophen_users",
    interval = "years"
  )
```

Editing functions always validate individual inputs. Their default
`validation = "none"` skips checks between components during editing;
check the complete SAP afterwards, or use `validation = "error"` in the
final editing call.

``` r

problems <- checkSap(sap, validation = "silent")
problems
#> # A tibble: 0 × 2
#> # ℹ 2 variables: path <chr>, message <chr>
```

## Construct from an existing list

[`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
accepts a named list, using the same validation and defaults as
[`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md).
Each list name becomes the analysis name. Omitting `data_source_name`
selects all data sources.

``` r

newSapAnalysis(list(
  mortality = list(
    analysis_type = "single_event_survival",
    target_cohort_name = "acetaminophen_users",
    outcome_cohort_name = "deaths",
    follow_up_days = 365
  )
))
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • mortality: single_event_survival
```
