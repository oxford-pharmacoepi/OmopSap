# Export a SAP to a JSON file

Export a SAP to a JSON file

## Usage

``` r
exportSap(sap, path = getwd(), validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- path:

  Directory in which to save the file. Missing directories are created,
  including parent directories.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The file path, invisibly. The file is named
`sap_<study_id>_<version>.json`, with dots in the version replaced by
dashes. Characters in the study ID other than letters, numbers, `_`,
`.`, and `-` are replaced by underscores. An existing file with the same
name is replaced.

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
