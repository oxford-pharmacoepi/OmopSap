# Data source modifications

``` r

library(OmopSap)
```

Data source modifications describe preparation steps to apply before the
study cohorts and analyses. They are stored in their supplied order
because changing the order can change the result. This vignette creates
the specifications in the SAP; constructing them does not modify a
database.

## Discover modification types

Use
[`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
to list types or inspect the arguments for one type.

``` r

sapTypeInfo("data_source_modification")
#> ── Data Source Modification Types [schema version: 0.1.0] ─────────────────────
#> • trim_observation_period: Trim observation period
#> • filter_type: Filter type concept ID
#> ℹ Supply a type to see its arguments, e.g.
#>   `sapTypeInfo("data_source_modification", "trim_observation_period")`.
sapTypeInfo("data_source_modification", "filter_type")
#> ── Data Source Modification Types = filter_type [schema version: 0.1.0] ───────
#> createSapDataSourceModification(modificationType = "filter_type", dataSourceName = character(), ...)
#> 
#> • table [omop_tables] -Required-
#>   OMOP clinical tables to filter.
#> • typeConceptId [omop_type_concept_ids] -Required-
#>   Type concept IDs to retain.
```

The following tables are generated from the same public type
information. `Required` means an argument must be supplied through
`...`.

| Type                    | Description             |
|:------------------------|:------------------------|
| trim_observation_period | Trim observation period |
| filter_type             | Filter type concept ID  |

### Common arguments

| Argument | Input | Default |
|:---|:---|:---|
| `modificationType` | One of the types listed above | Required |
| `dataSourceName` | Character vector of data source acronyms | [`character()`](https://rdrr.io/r/base/character.html) |
| `...` | Named parameters for the chosen type | See below |

`dataSourceName = character()` means all data sources. To restrict a
step, supply the acronyms used in `sap$data_sources`. Existence of these
references is checked by
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
after assembling the SAP.

### Type-specific arguments

#### `trim_observation_period`

| Argument  | Input type | Default  | Description                                  |
|:----------|:-----------|:---------|:---------------------------------------------|
| dateRange | date_range | Required | Observation dates; `NA` leaves a bound open. |

#### `filter_type`

| Argument | Input type | Default | Description |
|:---|:---|:---|:---|
| table | omop_tables | Required | OMOP clinical tables to filter. |
| typeConceptId | omop_type_concept_ids | Required | Type concept IDs to retain. |

A `date_range` is two ordered dates. An `NA` bound is open; both bounds
may be open. Dates can be supplied as `Date` values or ISO date strings.
`omop_tables` accepts one or more OMOP clinical table names, and
`omop_type_concept_ids` accepts positive whole-number type concept IDs.

For `table`, the supported names are `observation_period`,
`visit_occurrence`, `visit_detail`, `specimen`, `note`,
`condition_occurrence`, `drug_exposure`, `procedure_occurrence`,
`device_exposure`, `measurement`, `observation`, and `death`.

## Build an ordered collection

Create each step with
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md),
then combine the steps with [`c()`](https://rdrr.io/r/base/c.html). This
example first restricts observation dates for all sources, then retains
selected drug exposure record types in one source.

``` r

trim <- createSapDataSourceModification(
  modificationType = "trim_observation_period",
  dateRange = as.Date(c("2010-01-01", "2020-12-31"))
)

filter <- createSapDataSourceModification(
  modificationType = "filter_type",
  dataSourceName = "EPCD",
  table = "drug_exposure",
  typeConceptId = 32817L
)

modifications <- c(trim, filter)
modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)
#> • 2. filter_type (EPCD)
```

The collection has no names. A step is identified by its position,
starting at 1. Repeated steps are retained. Source acronyms, tables, and
concept IDs within a step are normalised and sorted; the steps
themselves keep their order.

``` r

modifications[[1]]
#> $data_source_modification_type
#> [1] "trim_observation_period"
#> 
#> $data_source_name
#> character(0)
#> 
#> $date_range
#> [1] "2010-01-01" "2020-12-31"
```

Type-specific parameters may be supplied in camel case or snake case.
Stored fields use snake case, such as `date_range` and
`type_concept_id`.

## Add and edit steps in a SAP

``` r

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSources = createSapDataSource("Example Primary Care Database", "EPCD"),
  dataSourceModifications = modifications
)

sap <- sap |>
  updateDataSourceModification(
    modificationId = 1,
    dateRange = as.Date(c("2015-01-01", NA))
  )

sap$data_source_modifications[[1]]
#> $data_source_modification_type
#> [1] "trim_observation_period"
#> 
#> $data_source_name
#> character(0)
#> 
#> $date_range
#> [1] "2015-01-01" NA
```

An update retains fields you do not supply. Changing `modificationType`
discards the previous type’s parameters, so supply all parameters
required by the new type. The source selection is retained unless you
also change it.

Append steps with
[`appendDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSourceModification.md);
they are added after the existing steps.

``` r

sap <- sap |>
  appendDataSourceModification(createSapDataSourceModification(
    "filter_type",
    table = "condition_occurrence",
    typeConceptId = 32817L
  ))

sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)
#> • 2. filter_type (EPCD)
#> • 3. filter_type (all data sources)
```

Remove by position. If several positions are supplied, they refer to the
collection before removal. Remaining steps move down, so review
positions before making further edits.

``` r

sap <- sap |>
  removeDataSourceModification(modificationId = 2)

sap$data_source_modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)
#> • 2. filter_type (all data sources)
checkSap(sap, validation = "error")
#> ✔ No problems detected in SAP.
```

Editing functions default to `validation = "none"` for cross-component
checks. Run
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
when the required data source descriptions have been added.

## Construct from a list

[`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md)
accepts a single step or a list of steps. This can be useful when
building specifications from existing R objects.

``` r

newSapDataSourceModification(list(
  list(
    data_source_modification_type = "trim_observation_period",
    date_range = as.Date(c("2010-01-01", NA))
  ),
  list(
    data_source_modification_type = "filter_type",
    data_source_name = "EPCD",
    table = "drug_exposure",
    type_concept_id = 32817L
  )
))
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)
#> • 2. filter_type (EPCD)
```
