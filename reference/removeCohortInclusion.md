# Remove cohort inclusion criteria by position

Remove one or more criteria from a cohort. See
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
for the inclusion types and arguments used to create replacement
criteria.

## Usage

``` r
removeCohortInclusion(sap, cohortName, inclusionId, validation = "none")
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

  One or more positive whole-number positions to remove. Positions refer
  to the original collection; duplicates are removed once. Unknown
  positions are reported and skipped.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object.

## Details

Remaining criteria keep their order and are numbered consecutively from
one. Removing every criterion leaves an empty inclusion collection.

## See also

[`appendCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCohortInclusion.md),
[`updateCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCohortInclusion.md)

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
  removeCohortInclusion("deaths", 1)
sap$cohorts$deaths$inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> ℹ No inclusion criteria.
```
