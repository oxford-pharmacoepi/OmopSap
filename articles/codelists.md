# Codelists

``` r

library(OmopSap)
library(omopgenerics)
library(dplyr)
```

Codelists define concepts used by the study. OmopSap accepts objects
created by **omopgenerics**, preserves their representation, and stores
them in a collection named by codelist. Cohorts refer to those names
through arguments such as `conceptSet`.

## Choose a representation

| Object class | Constructor in omopgenerics | Content |
|:---|:---|:---|
| `codelist` | [`newCodelist()`](https://darwin-eu.github.io/omopgenerics/reference/newCodelist.html) | Named lists of integer concept IDs |
| `codelist_with_details` | [`newCodelistWithDetails()`](https://darwin-eu.github.io/omopgenerics/reference/newCodelistWithDetails.html) | Named lists of tables containing concept IDs and additional details |
| `concept_set_expression` | [`newConceptSetExpression()`](https://darwin-eu.github.io/omopgenerics/reference/newConceptSetExpression.html) | Named lists of tables with concept IDs and expression flags |

The upstream constructors validate these representations. Pass their
results directly to OmopSap rather than adding classes to raw lists.

### Concept IDs

Use
[`newCodelist()`](https://darwin-eu.github.io/omopgenerics/reference/newCodelist.html)
when the definition is a set of concept IDs.

``` r

codes <- newCodelist(list(
  acetaminophen = c(1125315L, 1127078L)
))
codes
#> 
#> ── 1 codelist ──────────────────────────────────────────────────────────────────
#> 
#> - acetaminophen (2 codes)
```

The small sets in this vignette illustrate the API. A study’s final
definitions should contain the concepts selected for that study.

### Codelists with details

Use
[`newCodelistWithDetails()`](https://darwin-eu.github.io/omopgenerics/reference/newCodelistWithDetails.html)
to retain additional information with each concept. The example adds a
review source and validity dates.

``` r

details <- newCodelistWithDetails(list(
  reviewed_concepts = tibble(
    concept_id = c(1125315L, 1127078L),
    review_source = c("Study team", "Study team"),
    valid_start_date = as.Date(c("2010-01-01", "2010-01-01")),
    valid_end_date = as.Date(c(NA, NA))
  )
))
details
#> 
#> ── 1 codelist with details ─────────────────────────────────────────────────────
#> 
#> - reviewed_concepts (2 codes)
```

### Concept set expressions

Use
[`newConceptSetExpression()`](https://darwin-eu.github.io/omopgenerics/reference/newConceptSetExpression.html)
to retain expression flags: whether concepts are excluded, whether
descendants are included, and whether mapped concepts are included. The
omopgenerics constructor fills omitted flag columns with `FALSE`.
OmopSap stores the resulting expression; creating the SAP does not
resolve it against a vocabulary database.

``` r

expression <- newConceptSetExpression(list(
  acetaminophen_expression = tibble(
    concept_id = 1125315L,
    excluded = FALSE,
    descendants = TRUE,
    mapped = FALSE
  )
))
expression
#> 
#> ── 1 concept set expression ────────────────────────────────────────────────────
#> 
#> - acetaminophen_expression (1 concept criteria)
```

## Add codelists to a SAP

Pass one upstream object or a list containing several supported objects
to
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md).
The collection is sorted by name. Every codelist name must be non-empty
and unique across the supplied objects.

``` r

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  codelists = list(codes, details, expression)
)
```

``` r

sap$codelists
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 1 Codelists:
#>  - acetaminophen
#> • 1 Codelists with details:
#>  - reviewed_concepts
#> • 1 Concept set expressions:
#>  - acetaminophen_expression
names(sap$codelists)
#> [1] "acetaminophen"            "acetaminophen_expression"
#> [3] "reviewed_concepts"
```

Each stored entry contains `type`, identifying the original
representation, and `content`, a tibble. Even a plain codelist is stored
as a table with a `concept_id` column.

``` r

sap$codelists$acetaminophen$type
#> [1] "codelist"
sap$codelists$acetaminophen$content
#> # A tibble: 2 × 1
#>   concept_id
#>        <int>
#> 1    1125315
#> 2    1127078
```

### Column types

OmopSap casts columns to the following types when preparing codelists.
This keeps their types consistent when exporting and importing the SAP.

| Column                               | Stored type |
|:-------------------------------------|:------------|
| `concept_id`                         | Integer     |
| `valid_start_date`, `valid_end_date` | Date        |
| `excluded`, `descendants`, `mapped`  | Logical     |
| All other columns                    | Character   |

Additional columns can hold descriptive metadata. For example, a numeric
review score would be stored as character rather than retained as a
numeric column. OmopSap does not add columns that are absent from the
upstream object. Date strings must use `YYYY-MM-DD`. Invalid dates are
rejected; use `NA` for missing dates.

## Append, replace, and remove

Use
[`appendCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCodelist.md)
to add names that are not already present. It accepts several upstream
objects through `...`.

``` r

sap <- sap |>
  appendCodelist(newCodelist(list(
    additional_concepts = 1127433L
  )))

names(sap$codelists)
#> [1] "acetaminophen"            "acetaminophen_expression"
#> [3] "additional_concepts"      "reviewed_concepts"
```

[`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md)
replaces each matching codelist in full and adds any new names. Other
entries are retained. The codelist’s name comes from the upstream
object; naming an argument in `...` does not rename the codelist.

``` r

sap <- sap |>
  updateCodelist(newCodelist(list(
    acetaminophen = c(1125315L, 1127078L, 1127433L)
  )))

sap$codelists$acetaminophen$content
#> # A tibble: 3 × 1
#>   concept_id
#>        <int>
#> 1    1125315
#> 2    1127078
#> 3    1127433
```

Remove by codelist name:

``` r

sap <- sap |>
  removeCodelist("additional_concepts")

names(sap$codelists)
#> [1] "acetaminophen"            "acetaminophen_expression"
#> [3] "reviewed_concepts"
```

Appending an existing name produces an error; use
[`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md)
to replace it. Removing an unknown name reports it and leaves the other
entries unchanged.

## Refer to a codelist from a cohort

The `conceptSet` argument takes a name in the SAP rather than an
upstream codelist object.

``` r

sap <- sap |>
  appendCohort(createSapCohort(
    cohortName = "acetaminophen_users",
    cohortType = "concept",
    conceptSet = "acetaminophen"
  ))

checkSap(sap, validation = "error")
```

Constructors validate the argument’s input type.
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
checks that a referenced codelist exists after components have been
assembled. The editing functions default to `validation = "none"`,
allowing related components to be edited before running those
cross-component checks.

## Export and import

Use
[`exportSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/exportSap.md)
and
[`importSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/importSap.md)
to save the complete SAP. Codelist representations and the column types
listed above are retained.

``` r

outputDirectory <- tempfile("OmopSap-codelists-")
file <- exportSap(sap, path = outputDirectory)
importedSap <- importSap(file)

identical(importedSap$codelists, sap$codelists)
#> [1] TRUE

unlink(outputDirectory, recursive = TRUE)
```

See [Cohorts and inclusion
criteria](https://oxford-pharmacoepi.github.io/shinySAP/articles/cohorts.md)
for more about cohort definitions.
