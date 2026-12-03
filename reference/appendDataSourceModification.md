# Append data source modifications to a SAP

Add modifications created with
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
or
[`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md)
after the SAP's existing modifications. See
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
for available types and arguments.

## Usage

``` r
appendDataSourceModification(sap, dataSourceModifications, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- dataSourceModifications:

  An ordered `omop_sap_data_source_modification` collection created with
  [`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
  or
  [`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md).
  It may be empty or contain multiple steps. Their supplied order is
  preserved.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input objects are unchanged.

## Details

New steps are appended in their supplied order. Repeated steps are
retained. Appending an empty collection leaves the SAP unchanged.

## See also

[`updateDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSourceModification.md),
[`removeDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSourceModification.md)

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
  appendDataSourceModification(createSapDataSourceModification(
    "filter_type", table = "drug_exposure", typeConceptId = 32817L
  ))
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
```
