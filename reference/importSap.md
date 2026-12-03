# Import a SAP from a JSON file

Import a SAP from a JSON file

## Usage

``` r
importSap(file, validation = "message")
```

## Arguments

- file:

  Path to a JSON file written by
  [`exportSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/exportSap.md).

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

An `omop_sap` object. Its components are reconstructed and validated
using the schema version stored in the file.

## Details

Exporting and importing a constructed SAP preserves its component
classes, values, integer and double storage, missing values, and the
order of steps. Dates use `YYYY-MM-DD`; invalid or ambiguous date text
is rejected instead of becoming a missing value. The `generated_at`
timestamp remains a string with its original timezone offset
(`YYYY-MM-DDTHH:MM:SS+0000`).

## Examples

``` r
library(OmopSap)
library(omopgenerics)

sap <- createSap(
  study = createSapStudy("EUPAS00000000"),
  codelists = newCodelist(list(acetaminophen = c(1125315L, 1127078L)))
)
#> ✔ No problems detected in SAP.

file <- exportSap(sap, path = tempdir())
file.exists(file)
#> [1] TRUE

importedSap <- importSap(file)
#> ✔ No problems detected in SAP.
importedSap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> ! No Data Sources included in this study.
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 1 Codelists:
#>  - acetaminophen
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
