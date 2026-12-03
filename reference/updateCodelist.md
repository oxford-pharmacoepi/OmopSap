# Update codelists in a SAP

Update codelists in a SAP

## Usage

``` r
updateCodelist(sap, ..., validation = "none")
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

Codelists with matching names are replaced in full, and new names are
added. Other codelists are preserved. The resulting collection is sorted
by name. Duplicate names within the supplied codelists are rejected.
Supplying no codelists, or an empty collection, leaves the SAP
unchanged. Column types follow the codelist rules described in
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md).

## See also

[`appendCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCodelist.md),
[`removeCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCodelist.md)

## Examples

``` r
library(OmopSap)
library(omopgenerics)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  codelists = newCodelist(list(example = 1L))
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
#> • 1 Codelists:
#>  - example
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

newCodelists <- newCodelist(list(example = c(2L, 3L), another = 4L))
newCodelists
#> 
#> ── 2 codelists ─────────────────────────────────────────────────────────────────
#> 
#> - another (1 codes)
#> - example (2 codes)

sap <- sap |>
  updateCodelist(newCodelists)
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
#>  - another                          - example
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
sap$codelists$example
#> $type
#> [1] "codelist"
#> 
#> $content
#> # A tibble: 2 × 1
#>   concept_id
#>        <int>
#> 1          2
#> 2          3
#> 
```
