# Create a cohort inclusion criterion

Create an inclusion criterion with the arguments for its
`inclusionType`. Use `sapTypeInfo("cohort_inclusion")` to list available
types and `sapTypeInfo("cohort_inclusion", "require_age")` to see a
type's arguments, accepted inputs, and defaults. The same information is
listed below. Arguments without a default are required; omitted
arguments with defaults use those values.

## Usage

``` r
createSapCohortInclusion(inclusionType, ...)
```

## Arguments

- inclusionType:

  Inclusion type, one of: "require_age", "require_sex".

- ...:

  Named parameters, in camel case or snake case. See the parameters and
  defaults for each type below.

## Value

An `omop_sap_cohort_inclusion` collection containing one criterion.

## Details

Parameters are defined in `cohort_inclusion.csv`.

### `require_age`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `ageRange` | `interval` | Required | Age range in years. |
| `indexDate` | `character1` | `"cohort_start_date"` | Date column used to calculate age. |
| `atFirst` | `logical1` | `FALSE` | Apply only at each subject's first cohort entry. |

### `require_sex`

|           |        |          |                                    |
|-----------|--------|----------|------------------------------------|
| Parameter | Type   | Default  | Description                        |
| `sex`     | `sex1` | Required | Sex to retain: `Male` or `Female`. |

## See also

[`appendCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCohortInclusion.md),
[`updateCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCohortInclusion.md),
[`removeCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCohortInclusion.md)

## Examples

``` r
library(OmopSap)

age <- createSapCohortInclusion(
  "require_age", ageRange = c(18, 65)
)
sex <- createSapCohortInclusion("require_sex", sex = "Female")
inclusions <- c(age, sex)
inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> • 1. require_age
#> • 2. require_sex
```
