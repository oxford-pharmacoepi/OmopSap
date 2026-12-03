# Update the study metadata of a SAP

Update the study metadata of a SAP

## Usage

``` r
updateStudy(sap, field, value, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- field:

  One of the study fields (`study_id`, `title`, `authors`, `version`,
  and `description`).

- value:

  The value to assign, validated using the same rules as
  [`newSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapStudy.md).
  Character vectors for `title` and `description` are collapsed with
  newlines. Reset these fields with `""`, or clear authors with
  [`character()`](https://rdrr.io/r/base/character.html). Values cannot
  contain `NULL` or `NA`.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## Examples

``` r
library(OmopSap)

# create study metadata
study <- createSapStudy(studyId = "EUPAS00000000")
study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> • Description: ─

# nearly empty SAP
sap <- createSap(study = study)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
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

# update the title
sap <- sap |>
  updateStudy("title", "Effectiveness of drug B")
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
#> • Title: Effectiveness of drug B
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
```
