# Update a SAP data source modification by position

Change the type, data sources, or parameters of an existing
modification. See
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
for parameter tables, or use
`sapTypeInfo("data_source_modification", "filter_type")` to inspect one
type.

## Usage

``` r
updateDataSourceModification(sap, modificationId, ..., validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- modificationId:

  A single positive whole number identifying an existing modification by
  its position in `sap$data_source_modifications`.

- ...:

  Named fields to change: `modificationType`, `dataSourceName`, or
  type-specific parameters accepted by
  [`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md).
  Snake case field names are also accepted. Unspecified fields are
  retained. When changing type, old type-specific parameters are
  discarded and all parameters required by the new type must be
  supplied.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## See also

[`appendDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSourceModification.md),
[`removeDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSourceModification.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSources = createSapDataSource("Example data source", "EDS"),
  dataSourceModifications = createSapDataSourceModification(
    "trim_observation_period", dateRange = c("2010-01-01", "2020-12-31")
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
#> • Example data source (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)

sap <- sap |>
  updateDataSourceModification(1, dataSourceName = "EDS")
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
sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (EDS)
```
