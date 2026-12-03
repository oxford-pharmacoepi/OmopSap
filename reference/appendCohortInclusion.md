# Append inclusion criteria to a cohort

Add criteria created with
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
or
[`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md)
after the cohort's existing criteria. See
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
for available types and their arguments.

## Usage

``` r
appendCohortInclusion(sap, cohortName, inclusions, validation = "none")
```

## Arguments

- sap:

  An `omop_sap` object.

- cohortName:

  A cohort name, supplied as a single non-empty string.
  [`removeCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  also accepts a character vector of names. Names identify entries in
  `sap$cohorts` and must be unique within a SAP.

- inclusions:

  An ordered `omop_sap_cohort_inclusion` collection created with
  [`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
  or
  [`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md).
  It may be empty or contain multiple criteria. Their supplied order is
  preserved.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object.

## Details

Criteria are appended in their supplied order. Repeated criteria are
retained. Appending an empty collection leaves the SAP unchanged.

## See also

[`updateCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCohortInclusion.md),
[`removeCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCohortInclusion.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  cohorts = createSapCohort("deaths", "death")
)
#> ✔ No problems detected in SAP.
sap <- sap |>
  appendCohortInclusion("deaths", createSapCohortInclusion(
    "require_age", ageRange = c(18, Inf)
  ))
sap$cohorts$deaths$inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> • 1. require_age
```
