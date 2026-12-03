# Create a SAP data source modification

Create a modification with the arguments for its `modificationType`. Use
`sapTypeInfo("data_source_modification")` to list available types and
`sapTypeInfo("data_source_modification", "filter_type")` to see a type's
arguments, accepted inputs, and defaults. The same information is listed
below. Arguments without a default are required.

## Usage

``` r
createSapDataSourceModification(
  modificationType,
  dataSourceName = character(),
  ...
)
```

## Arguments

- modificationType:

  Modification type, one of: "trim_observation_period", "filter_type".
  Parameters are defined in `data_source_modifications.csv`.

- dataSourceName:

  A character vector of unique, non-empty data source acronyms. Use
  [`character()`](https://rdrr.io/r/base/character.html) to select all
  data sources.

- ...:

  Named type-specific parameters, in camel case or snake case. See the
  required parameters for each type below.

## Value

An `omop_sap_data_source_modification` collection containing one step.

## Details

Parameters are stored as fields of the modification, using snake case.
Source acronyms, tables, and concept IDs are sorted for consistent
storage; the order of modifications in a collection is preserved.

### `trim_observation_period`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `dateRange` | `date_range` | Required | Observation dates; `NA` leaves a bound open. |

### `filter_type`

|  |  |  |  |
|----|----|----|----|
| Parameter | Type | Default | Description |
| `table` | `omop_tables` | Required | OMOP clinical tables to filter. |
| `typeConceptId` | `omop_type_concept_ids` | Required | Type concept IDs to retain. |

## See also

[`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md),
[`appendDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSourceModification.md),
[`updateDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSourceModification.md),
[`removeDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSourceModification.md)

## Examples

``` r
library(OmopSap)

trim <- createSapDataSourceModification(
  "trim_observation_period", dateRange = c("2010-01-01", "2020-12-31")
)
trim
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)

filter <- createSapDataSourceModification(
  "filter_type", dataSourceName = "EDS", table = "drug_exposure",
  typeConceptId = c(32817L, 32818L)
)
filter
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. filter_type (EDS)

modifications <- c(trim, filter)
modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)
#> • 2. filter_type (EDS)
modifications[[1]]
#> $data_source_modification_type
#> [1] "trim_observation_period"
#> 
#> $data_source_name
#> character(0)
#> 
#> $date_range
#> [1] "2010-01-01" "2020-12-31"
#> 
```
