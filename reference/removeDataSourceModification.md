# Remove data source modifications from a SAP by position

Remove one or more modifications from the SAP. See
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
for the types and arguments used to create replacement modifications.

## Usage

``` r
removeDataSourceModification(sap, modificationId, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- modificationId:

  One or more positive whole-number positions to remove from
  `sap$data_source_modifications`. Positions refer to the original
  collection, before any removal; duplicates are removed once. Unknown
  positions are reported and skipped.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged. Removing
every step leaves an empty `omop_sap_data_source_modification`
collection.

## See also

[`appendDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSourceModification.md),
[`updateDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSourceModification.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSourceModifications = createSapDataSourceModification(
    "filter_type", table = "drug_exposure", typeConceptId = 32817L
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
#> ! No Data Sources included in this study.
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. filter_type (all data sources)

sap <- sap |>
  removeDataSourceModification(1)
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
sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> ! No Data Source Modifications included in this study.
```
