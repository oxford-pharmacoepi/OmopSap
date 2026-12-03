# Create the study metadata component of a SAP

Create the study metadata component of a SAP

## Usage

``` r
createSapStudy(
  studyId,
  title = "",
  authors = character(),
  version = "1.0.0",
  description = ""
)
```

## Arguments

- studyId:

  Immutable study identifier, supplied as a single string.

- title:

  Study title. Character vectors are collapsed with newlines. Defaults
  to `""` when no title is supplied.

- authors:

  Character vector of study authors. Defaults to an empty character
  vector.

- version:

  Study version label, supplied as a single string containing only
  numbers, `.` or `-`.

- description:

  Study description. Character vectors are collapsed with newlines.
  Defaults to `""` when no description is supplied.

## Value

An object of class `omop_sap_study`.

## Details

Arguments cannot contain `NULL` or `NA`. To reset the title or
description, use `""`; to clear the authors, use
[`character()`](https://rdrr.io/r/base/character.html). Empty fields are
displayed as a dash when printed.

## Examples

``` r
library(OmopSap)

study <- createSapStudy("EUPAS00000000000")
study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> • Description: ─

study <- createSapStudy(
  studyId = "EUPAS00000000000",
  title = "Effectiveness of drug A",
  authors = c("Martí Català", "Shihao Shenzhang", "Niko Moller-Grell"),
  version = "1.2.10",
  description = "This study assesses the effectiveness of drug A in the UK."
)
study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000000
#> • Title: Effectiveness of drug A
#> • Authors: Martí Català & Shihao Shenzhang & Niko Moller-Grell
#> • Version: ‘1.2.10’
#> • Description: This study assesses the effectiveness of drug A in the UK.

print(study, description = FALSE)
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS00000000000
#> • Title: Effectiveness of drug A
#> • Authors: Martí Català & Shihao Shenzhang & Niko Moller-Grell
#> • Version: ‘1.2.10’
```
