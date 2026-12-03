# Create a complete SAP from its components

Create a complete SAP from its components

## Usage

``` r
createSap(
  study,
  dataSources = list(),
  dataSourceModifications = list(),
  codelists = list(),
  cohorts = list(),
  analyses = list(),
  validation = "message"
)
```

## Arguments

- study:

  An `omop_sap_study` object.

- dataSources:

  An `omop_sap_data_source` collection created with
  [`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
  or
  [`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md).
  It may be empty or contain multiple data sources, identified by unique
  acronyms.

- dataSourceModifications:

  An ordered `omop_sap_data_source_modification` collection created with
  [`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
  or
  [`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md).
  It may be empty or contain multiple steps. Their supplied order is
  preserved.

- codelists:

  External `omopgenerics` codelist objects, a list of these objects, or
  a prepared `omop_sap_codelist` collection. Columns are cast to integer
  for `concept_id`, Date for `valid_start_date` and `valid_end_date`,
  logical for `excluded`, `descendants`, and `mapped`, and character for
  all other columns.

- cohorts:

  A named `omop_sap_cohort` collection created with
  [`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  or
  [`newSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md).
  Names must be unique within the collection. Each cohort contains one
  base cohort and ordered inclusion criteria.

- analyses:

  A named `omop_sap_analysis` collection created with
  [`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  or
  [`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md).
  Names must be unique within the collection.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

An object of class `omop_sap`.

## Details

`study`, `dataSources`, `dataSourceModifications`, `cohorts`, and
`analyses` also accept raw lists. These are validated by
[`newSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapStudy.md),
[`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md),
[`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md),
[`newSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md),
and
[`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md),
respectively. Unused names on parameter vectors and grouping lists are
removed during construction. Names identifying data sources, codelists,
cohorts, and analyses are retained.

## Examples

``` r
library(OmopSap)
library(omopgenerics)

# create study metadata
study <- createSapStudy(studyId = "EUPAS00000000")
study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> • Description: ─

# create data source
dataSource <- createSapDataSource(
  dataSourceName = "Example data",
  dataSourceAcronym = "ED"
)

# create codelists
codelists <- newCodelist(list(
  acetaminophen = c(1125315L, 1127078L, 1127433L, 19133768L, 40162522L)
))
codelists
#> 
#> ── 1 codelist ──────────────────────────────────────────────────────────────────
#> 
#> - acetaminophen (5 codes)

# create cohorts
cohorts <- createSapCohort(
  cohortName = "acetaminophen_users",
  cohortType = "concept",
  conceptSet = "acetaminophen"
)

sap <- createSap(
  study = study,
  dataSources = dataSource,
  codelists = codelists,
  cohorts = cohorts
)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data (ED)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 1 Codelists:
#>  - acetaminophen
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • acetaminophen_users: concept, 0 inclusion criteria
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
