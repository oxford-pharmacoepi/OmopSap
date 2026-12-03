# Append codelists to a SAP

Append codelists to a SAP

## Usage

``` r
appendCodelist(sap, ..., validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- ...:

  One or more `codelist`, `codelist_with_details`, or
  `concept_set_expression` objects created with omopgenerics. Codelist
  names come from the objects; names assigned to arguments in `...` are
  ignored.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input objects are unchanged.

## Details

Existing and appended codelists are sorted by name. Duplicate names,
including names already present in the SAP, are rejected; use
[`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md)
to replace existing codelists. Supplying no codelists, or an empty
collection, leaves the SAP unchanged. Column types follow the codelist
rules described in
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md).

## See also

[`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md),
[`removeCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCodelist.md)

## Examples

``` r
library(OmopSap)
library(omopgenerics)
#> 
#> Attaching package: ‘omopgenerics’
#> The following object is masked from ‘package:stats’:
#> 
#>     filter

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
  appendCodelist(
    newCodelist(list(first = c(1L, 2L))),
    newCodelist(list(second = 3L))
  )
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> ! No Data Sources included in this study.
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 2 Codelists:
#>  - first                            - second
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
