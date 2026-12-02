
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# shinySAP

<!-- badges: start -->

[![R-CMD-check](https://github.com/oxford-pharmacoepi/shinySAP/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/oxford-pharmacoepi/shinySAP/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

The goal of **shinySAP** is to create structured, reproducible
Statistical Analysis Plans (SAPs) for studies using the OMOP Common Data
Model.

Build a plan from study metadata, data source descriptions, codelists,
cohort definitions, and analyses. The package validates their inputs,
checks references between components, and saves the complete plan as
JSON. You can write and review a plan without connecting to a database.

## Installation

You can install the development version of shinySAP from
[GitHub](https://github.com/oxford-pharmacoepi/shinySAP) with:

``` r
# install.packages("pak")
pak::pkg_install("oxford-pharmacoepi/shinySAP")
```

## Example

This example defines a population, a concept cohort, and an incidence
analysis. The concept IDs illustrate the API; use reviewed codelists for
your study.

``` r
library(shinySAP)

study <- createSapStudy(
  studyId = "SAP-EXAMPLE",
  title = "Incidence of recorded diabetes",
  authors = c("First author", "Second author")
)

sources <- createSapDataSource(
  dataSourceName = "Example primary care database",
  dataSourceAcronym = "EDS",
  geography = "United Kingdom"
)

codelists <- omopgenerics::newCodelist(list(diabetes = 201826L))

cohorts <- c(
  createSapCohort("population", "denominator"),
  createSapCohort("cases", "concept", conceptSet = "diabetes")
)

analyses <- createSapAnalysis(
  analysisName = "diabetes_incidence",
  analysisType = "incidence",
  denominatorCohortName = "population",
  outcomeCohortName = "cases",
  interval = "years"
)

sap <- createSap(
  study = study,
  dataSources = sources,
  codelists = codelists,
  cohorts = cohorts,
  analyses = analyses
)
#> ✔ No problems detected in SAP.
```

Codelists, cohorts, and analyses are identified by name; data sources
use their acronyms. Editing functions return the updated SAP and work
with native pipes:

``` r
sap <- sap |>
  updateCohort("population", daysPriorObservation = 365) |>
  updateAnalysis("diabetes_incidence", washout = 365)

sap$analyses
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • diabetes_incidence: incidence
checkSap(sap)
#> ✔ No problems detected in SAP.
```

The plan records the definitions and analysis settings. Creating it does
not generate cohorts or run the estimators against a database.

## Save and share a plan

`exportSap()` writes a JSON file; `importSap()` reconstructs its
components, including dates, codelists, and ordered inclusion criteria.

``` r
path <- tempfile("shinySAP-")
file <- exportSap(sap, path = path, validation = "error")
#> ✔ No problems detected in SAP.
#> ! Directory does not exist, attempting to create.
basename(file)
#> [1] "sap_SAP-EXAMPLE_1-0-0.json"

importedSap <- importSap(file)
#> ✔ No problems detected in SAP.
identical(importedSap, sap)
#> [1] TRUE
```

## Learn more

Start with [Creating a SAP
programmatically](https://oxford-pharmacoepi.github.io/shinySAP/articles/getting-started.html)
for a complete example, including data source modifications, cohort
inclusions, and reference checking.

| Component | Guide |
|----|----|
| Study | [Identifiers, authors, and versioning](https://oxford-pharmacoepi.github.io/shinySAP/articles/study.html) |
| Data sources | [Descriptions and acronyms](https://oxford-pharmacoepi.github.io/shinySAP/articles/data-sources.html) |
| Data source modifications | [Types, arguments, and ordered steps](https://oxford-pharmacoepi.github.io/shinySAP/articles/data-source-modifications.html) |
| Codelists | [Codelists, details, and concept set expressions](https://oxford-pharmacoepi.github.io/shinySAP/articles/codelists.html) |
| Cohorts | [Base cohorts and ordered inclusion criteria](https://oxford-pharmacoepi.github.io/shinySAP/articles/cohorts.html) |
| Analyses | [Analysis types, arguments, and defaults](https://oxford-pharmacoepi.github.io/shinySAP/articles/analyses.html) |

Use `sapTypeInfo("cohort")` to list available cohort types, or
`sapTypeInfo("cohort", "concept")` to inspect one type’s arguments and
defaults. The same helper covers `"cohort_inclusion"`,
`"data_source_modification"`, and `"analysis"`.

See the [function
reference](https://oxford-pharmacoepi.github.io/shinySAP/reference/) for
individual functions and the [developer
guide](https://oxford-pharmacoepi.github.io/shinySAP/articles/developing-shinysap.html)
for extending the CSV definitions. Report problems and suggestions in
[GitHub issues](https://github.com/oxford-pharmacoepi/shinySAP/issues).
