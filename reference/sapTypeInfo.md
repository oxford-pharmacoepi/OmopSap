# Discover SAP types and their arguments

List the available types for a component, or inspect the arguments,
defaults, and input descriptions for one type. This uses the same CSV
definitions as the component help pages.

## Usage

``` r
sapTypeInfo(
  component,
  type = NULL,
  sapSchemaVersion = currentSapSchemaVersion()
)
```

## Arguments

- component:

  One of `"cohort"`, `"cohort_inclusion"`, `"data_source_modification"`,
  or `"analysis"`.

- type:

  A type name. With `NULL`, list the available types.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

## Value

Invisibly, a tibble with `type` and `label` when `type = NULL`, or
`argument`, `type`, `default`, and `description` for a selected type. In
the returned argument table, `NA` in `default` means required.

## Details

The argument information describes type-specific parameters supplied
through `...`. Common arguments such as `cohortName`, `analysisName`,
and `dataSourceName` are documented in the corresponding constructor. A
default shown as `Required` means the argument must be supplied. Omitted
arguments with defaults receive those values when the component is
constructed.

## Input types

- `character1`: one character string.

- `codelist_name`: one codelist name in the SAP.

- `cohort_name`: one cohort name; `cohort_names`: one or more unique
  cohort names in the SAP.

- `source_names`: data source acronyms;
  [`character()`](https://rdrr.io/r/base/character.html) means all data
  sources.

- `logical1`: `TRUE` or `FALSE`.

- `interval`: two ordered numbers; infinite bounds are allowed.

- `intervals`: a list of intervals.

- `date_range`: two ordered dates; `NA` leaves a bound open.

- `positive_integer`: one non-negative whole number; `Inf` is allowed.

- `integer`: one whole number; `Inf` is allowed.

- `date`: one date.

- `strata`: a list of non-empty character vectors naming grouping
  columns.

- `time_interval`: `"weeks"`, `"months"`, `"quarters"`, `"years"`, or
  `"overall"`; `prevalence_interval` excludes `"overall"`.

- `time_point`: `"start"`, `"middle"`, or `"end"`.

- `level`: `"person"` or `"record"`.

- `sex`, `sex1`, `cohort_exit`, and `cohort_overlap`: choices shown in
  the argument description.

- `omop_tables`: OMOP clinical table names.

- `omop_type_concept_ids`: positive whole-number OMOP type concept IDs.

Reference names are checked by
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
after components are assembled into a SAP.

## See also

[`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md),
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md),
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md),
[`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)

## Examples

``` r
library(OmopSap)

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
#> • conceptSet [codelist_name] -Required-
#>   Name of a codelist in the SAP.
#> • exit [cohort_exit] = "event_end_date"
#>   Exit date: `event_end_date` or `event_start_date`.
#> • overlap [cohort_overlap] = "merge"
#>   Handle overlapping entries: `merge` or `extend`.
#> • useRecordsBeforeObservation [logical1] = FALSE
#>   Include records before observation starts.
sapTypeInfo("cohort_inclusion", "require_age")
#> ── Cohort Inclusion Types = require_age [schema version: 0.1.0] ───────────────
#> createSapCohortInclusion(inclusionType = "require_age", ...)
#> • ageRange [interval] -Required-
#>   Age range in years.
#> • indexDate [character1] = "cohort_start_date"
#>   Date column used to calculate age.
#> • atFirst [logical1] = FALSE
#>   Apply only at each subject's first cohort entry.
sapTypeInfo("data_source_modification", "filter_type")
#> ── Data Source Modification Types = filter_type [schema version: 0.1.0] ───────
#> createSapDataSourceModification(modificationType = "filter_type", dataSourceName = character(), ...)
#> • table [omop_tables] -Required-
#>   OMOP clinical tables to filter.
#> • typeConceptId [omop_type_concept_ids] -Required-
#>   Type concept IDs to retain.
sapTypeInfo("analysis", "incidence")
#> ── Analysis Types = incidence [schema version: 0.1.0] ─────────────────────────
#> createSapAnalysis(analysisName, analysisType = "incidence", dataSourceName = character(), ...)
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
