# Update a cohort inclusion criterion by position

Change the type or parameters of an existing inclusion criterion. See
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
for parameter tables, or use
`sapTypeInfo("cohort_inclusion", "require_age")` to inspect one type.

## Usage

``` r
updateCohortInclusion(sap, cohortName, inclusionId, ..., validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- cohortName:

  A cohort name, supplied as a single non-empty string.
  [`removeCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  also accepts a character vector of names. Names identify entries in
  `sap$cohorts` and must be unique within a SAP.

- inclusionId:

  A single positive whole-number position identifying an existing
  criterion in the cohort.

- ...:

  Named fields to change, in camel case or snake case. Unspecified
  fields are retained. When changing `inclusionType`, old parameters are
  discarded and all parameters required by the new type must be
  supplied.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object.

## See also

[`appendCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCohortInclusion.md),
[`removeCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCohortInclusion.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  cohorts = createSapCohort("deaths", "death", inclusions =
    createSapCohortInclusion("require_sex", sex = "Female"))
)
#> ✔ No problems detected in SAP.
sap <- sap |>
  updateCohortInclusion("deaths", 1, sex = "Male")
sap$cohorts$deaths$inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> • 1. require_sex
```
