# Remove data sources from a SAP

Remove data sources from a SAP

## Usage

``` r
removeDataSource(sap, dataSourceName, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- dataSourceName:

  Non-empty character vector of data source acronyms to remove, as
  listed in `names(sap$data_sources)`.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## Details

Unknown acronyms produce an informational message and are skipped.
Removing all sources leaves an empty `omop_sap_data_source` collection.

## See also

[`appendDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSource.md),
[`updateDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSource.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSources = c(
    createSapDataSource("Example data source", "EDS"),
    createSapDataSource("Another data source", "ADS")
  )
)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Another data source (ADS)
#> • Example data source (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

sap <- sap |>
  removeDataSource("EDS")
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Another data source (ADS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
