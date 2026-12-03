# Append data sources to a SAP

Append data sources to a SAP

## Usage

``` r
appendDataSource(sap, dataSources, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- dataSources:

  An `omop_sap_data_source` collection created with
  [`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
  or
  [`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md).
  It may be empty or contain multiple data sources, identified by unique
  acronyms.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## Details

Existing and appended sources are validated and sorted by acronym.
Duplicate acronyms, including duplicates of existing sources, are
rejected.

## See also

[`updateDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSource.md),
[`removeDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSource.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(study = createSapStudy("EUPAS1000000000"))
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> ! No Data Sources included in this study.
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

sap <- sap |>
  appendDataSource(createSapDataSource("Example data source", "EDS"))
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

sap <- sap |>
  appendDataSource(c(
    createSapDataSource("Another data source", "ADS"),
    createSapDataSource("Third data source", "TDS")
  ))
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Another data source (ADS)
#> • Example data source (EDS)
#> • Third data source (TDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
