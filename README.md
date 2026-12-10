
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# OmopSap

<!-- badges: start -->

[![R-CMD-check](https://github.com/oxford-pharmacoepi/OmopSap/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/oxford-pharmacoepi/OmopSap/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![Codecov test
coverage](https://codecov.io/gh/oxford-pharmacoepi/OmopSap/graph/badge.svg)](https://app.codecov.io/gh/oxford-pharmacoepi/OmopSap)
<!-- badges: end -->

The goal of **OmopSap** is to create structured, reproducible
Statistical Analysis Plans (SAPs) for studies using the OMOP Common Data
Model.

The package validates inputs, checks references between components, and
saves the complete plan as JSON. You can write and review a plan without
connecting to a database.

## Installation

You can install the development version of OmopSap from
[GitHub](https://github.com/oxford-pharmacoepi/OmopSap) with:

``` r
# install.packages("pak")
library(pak)

pkg_install("oxford-pharmacoepi/OmopSap")
```

## The SAP object

A SAP contains six component groups:

- **Study:** metadata such as the study identifier, title, and authors.
- **Data sources:** descriptions of the databases participating in the
  study.
- **Data source modifications:** ordered preprocessing steps, such as
  retaining drug dispensations rather than prescriptions.
- **Codelists:** named concept sets used to define cohorts or analyses.
- **Cohorts:** named definitions, each with one base cohort and zero or
  more ordered inclusion criteria.
- **Analyses:** named specifications of the analyses to conduct.

Study metadata is required. The other groups can be left empty and added
later.

## Example

Create the components separately, then combine them with `createSap()`.
This example defines two data sources, an adult population, a diabetes
cohort with an age inclusion criterion, and an incidence analysis. The
concept IDs illustrate the API; use reviewed codelists for your study.

``` r
library(OmopSap)
library(omopgenerics)
```

``` r
# create the study metadata
study <- createSapStudy(
  studyId = "SAP-EXAMPLE",
  title = "Incidence of recorded diabetes in adults",
  authors = c("First author", "Second author")
)

# define two data sources
sources <- c(
  createSapDataSource(
    dataSourceName = "Example primary care",
    dataSourceAcronym = "EPC",
    geography = "United Kingdom"
  ),
  createSapDataSource(
    dataSourceName = "Example secondary care",
    dataSourceAcronym = "ESC",
    geography = "United Kingdom"
  )
)

# create two codelists
codelists <- newCodelist(list(
  diabetes = 201826L,
  acetaminophen = 1125315L
))

# define the population and cases
cohorts <- c(
  createSapCohort(
    cohortName = "population",
    cohortType = "denominator",
    ageGroup = list(c(18, Inf))
  ),
  createSapCohort(
    cohortName = "cases",
    cohortType = "concept",
    conceptSet = "diabetes",
    inclusions = createSapCohortInclusion(
      inclusionType = "require_age",
      ageRange = c(18, Inf)
    )
  )
)

# define an incidence analysis
analyses <- createSapAnalysis(
  analysisName = "diabetes_incidence",
  dataSourceName = c("EPC", "ESC"),
  analysisType = "incidence",
  denominatorCohortName = "population",
  outcomeCohortName = "cases",
  interval = "years"
)

# combine the components into a SAP
sap <- createSap(
  study = study,
  dataSources = sources,
  codelists = codelists,
  cohorts = cohorts,
  analyses = analyses
)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: SAP-EXAMPLE
#> • Title: Incidence of recorded diabetes in adults
#> • Authors: First author & Second author
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example primary care (EPC)
#> • Example secondary care (ESC)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 2 Codelists:
#>  - acetaminophen                    - diabetes
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • cases: concept, 1 inclusion criteria
#> • population: denominator, 0 inclusion criteria
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • diabetes_incidence: incidence
```

Codelist, cohort, and analysis names must be unique within their
respective groups. Data sources are identified by unique acronyms.
Modifications and inclusion criteria retain their supplied order.

Analyses use all data sources by default. Set `dataSourceName` to select
specific data source acronyms.

Editing functions return the updated SAP and work with native pipes:

``` r
sap <- sap |>
  updateCohort("population", daysPriorObservation = 365) |>
  updateAnalysis("diabetes_incidence", washout = 365)

sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: SAP-EXAMPLE
#> • Title: Incidence of recorded diabetes in adults
#> • Authors: First author & Second author
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example primary care (EPC)
#> • Example secondary care (ESC)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 2 Codelists:
#>  - acetaminophen                    - diabetes
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • cases: concept, 1 inclusion criteria
#> • population: denominator, 0 inclusion criteria
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • diabetes_incidence: incidence
```

The plan records the definitions and analysis settings. Creating it does
not generate cohorts or run the estimators against a database.

## Save and share a plan

`exportSap()` writes JSON by default; `importSap()` reconstructs its
components, including dates, codelists, and ordered inclusion criteria.
Use `type = "docx"`, `"html"`, or `"md"` to export a readable document.

``` r
path <- tempfile("OmopSap-")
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
programmatically](https://oxford-pharmacoepi.github.io/OmopSap/articles/getting-started.html)
for a complete example, including data source modifications, cohort
inclusions, and reference checking.

| Component | Guide |
|----|----|
| Study | [Identifiers, authors, and versioning](https://oxford-pharmacoepi.github.io/OmopSap/articles/study.html) |
| Data sources | [Descriptions and acronyms](https://oxford-pharmacoepi.github.io/OmopSap/articles/data-sources.html) |
| Data source modifications | [Types, arguments, and ordered steps](https://oxford-pharmacoepi.github.io/OmopSap/articles/data-source-modifications.html) |
| Codelists | [Codelists, codelists with details, and concept set expressions](https://oxford-pharmacoepi.github.io/OmopSap/articles/codelists.html) |
| Cohorts | [Base cohorts and ordered inclusion criteria](https://oxford-pharmacoepi.github.io/OmopSap/articles/cohorts.html) |
| Analyses | [Analysis types, arguments, and defaults](https://oxford-pharmacoepi.github.io/OmopSap/articles/analyses.html) |

Use `sapSchemaInfo("cohort")` to list available cohort types, or
`sapSchemaInfo("cohort", "concept")` to inspect one type’s arguments and
defaults. The same helper covers `"cohort_inclusion"`,
`"data_source_modification"`, and `"analysis"`.

See the [function
reference](https://oxford-pharmacoepi.github.io/OmopSap/reference/) for
individual functions and the [developer
guide](https://oxford-pharmacoepi.github.io/OmopSap/articles/developing-omopsap.html)
for extending the CSV definitions. Report problems and suggestions in
[GitHub issues](https://github.com/oxford-pharmacoepi/OmopSap/issues).
