# Study metadata

``` r

library(OmopSap)
```

The study component describes the study as a whole: its identifier,
title, authors, version, and description. Create it with
[`createSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapStudy.md)
and pass it to
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md).

## Create study metadata

Only `studyId` is required. It is the study’s identifier, such as its
registration number; the title can change without changing that
identifier.

``` r

study <- createSapStudy(
  studyId = "EUPAS1000000000",
  title = "Acetaminophen use in routine care",
  authors = c("Alice Smith", "Ben Jones"),
  version = "1.0.0",
  description = c(
    "Describe acetaminophen use in routinely collected healthcare data.",
    "Estimate incidence in adults during the study period."
  )
)
```

``` r

study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: Acetaminophen use in routine care
#> • Authors: Alice Smith & Ben Jones
#> • Version: ‘1.0.0’
#> • Description: Describe acetaminophen use in routinely collected healthcare
#>   data. Estimate incidence in adults during the study period.
```

| Argument | Input | Default |
|:---|:---|:---|
| `studyId` | One string identifying the study | Required |
| `title` | Character vector, joined with newlines | `""` |
| `authors` | Character vector of author names | [`character()`](https://rdrr.io/r/base/character.html) |
| `version` | One string containing only numbers, `.` and `-` | `"1.0.0"` |
| `description` | Character vector, joined with newlines | `""` |

These fields cannot contain `NULL` or `NA`. Use `""` for an empty title
or description and
[`character()`](https://rdrr.io/r/base/character.html) for an empty
author list. Empty fields are shown as a dash when printing.

The study version is your document version. It is separate from
`sapSchemaVersion(sap)`, which identifies the structure used to store
the SAP.

## Add the study to a SAP

``` r

sap <- createSap(study = study)
#> ✔ No problems detected in SAP.
sap$study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: Acetaminophen use in routine care
#> • Authors: Alice Smith & Ben Jones
#> • Version: ‘1.0.0’
#> • Description: Describe acetaminophen use in routinely collected healthcare
#>   data. Estimate incidence in adults during the study period.
```

The stored field names use snake case, so the identifier is available as
`sap$study$study_id`. Constructor arguments use camel case where a name
has more than one word.

## Update metadata

Use
[`updateStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateStudy.md)
with a stored field name: `study_id`, `title`, `authors`, `version`, or
`description`. Assign the returned SAP to keep the change.

``` r

sap <- sap |>
  updateStudy("title", "Acetaminophen use among adults in routine care") |>
  updateStudy("authors", c("Alice Smith", "Ben Jones", "Carla Lee")) |>
  updateStudy("version", "1.1.0")

sap$study
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: Acetaminophen use among adults in routine care
#> • Authors: Alice Smith & Ben Jones & Carla Lee
#> • Version: ‘1.1.0’
#> • Description: Describe acetaminophen use in routinely collected healthcare
#>   data. Estimate incidence in adults during the study period.
```

To clear an optional text field, supply its empty value:

``` r

sap <- sap |>
  updateStudy("description", "")

sap$study$description
#> [1] ""
```

[`updateStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateStudy.md)
validates the field being changed. Its `validation` argument controls
the additional cross-component checks performed by
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md);
the default, `"none"`, is useful while assembling a plan.

## Construct from a list

[`newSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapStudy.md)
is useful when metadata already exists as a named list. Supply all five
fields using their stored names, including empty values where needed.

``` r

newSapStudy(list(
  study_id = "EUPAS1000000000",
  title = "Acetaminophen use in routine care",
  authors = c("Alice Smith", "Ben Jones"),
  version = "1.0.0",
  description = "Describe acetaminophen use in adults."
))
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: Acetaminophen use in routine care
#> • Authors: Alice Smith & Ben Jones
#> • Version: ‘1.0.0’
#> • Description: Describe acetaminophen use in adults.
```

For the complete workflow, see [Create a SAP
programmatically](https://oxford-pharmacoepi.github.io/shinySAP/articles/getting-started.md).
