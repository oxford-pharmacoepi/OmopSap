# Remove codelists from a SAP

Remove codelists from a SAP

## Usage

``` r
removeCodelist(sap, codelistName, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- codelistName:

  Character vector of codelist names to remove, as listed in
  `names(sap$codelists)`. Names must not be missing or empty.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## Details

Unknown names produce an informational message and are skipped. Removing
all codelists leaves an empty `omop_sap_codelist` collection. Supplying
[`character()`](https://rdrr.io/r/base/character.html) reports that no
codelists were removed and leaves the SAP unchanged.

## See also

[`appendCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCodelist.md),
[`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md)

## Examples

``` r
library(OmopSap)
library(omopgenerics)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  codelists = newCodelist(list(first = 1L, second = 2L))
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
#> • 2 Codelists:
#>  - first                            - second
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

sap <- sap |>
  removeCodelist("first")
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
#>  - second
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
