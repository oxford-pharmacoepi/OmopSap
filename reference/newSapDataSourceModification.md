# Construct an ordered collection of data source modifications

Construct modifications from lists. Use
[`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
to create a modification with named arguments and see the parameter
tables for each type.
`sapTypeInfo("data_source_modification", "filter_type")` shows the
inputs for one type; omit the type to list all available modifications.

## Usage

``` r
newSapDataSourceModification(x)
```

## Arguments

- x:

  A named modification list, a list of modification lists, or an
  `omop_sap_data_source_modification` collection. Each modification
  contains `data_source_modification_type`, `data_source_name`, and the
  parameters declared for its type in the versioned CSV definition.
  Camel case parameter names are accepted and stored in snake case.
  Missing `data_source_name` defaults to
  [`character()`](https://rdrr.io/r/base/character.html), meaning all
  data sources.

## Value

An object of class `omop_sap_data_source_modification`.

## Details

The result is an unnamed, ordered collection. A modification's
identifier is its position: use `x[[1]]` to read the first modification.
Input collection names are discarded; repeated modifications remain
separate. Combining collections preserves their order. Removing a
modification shifts subsequent positions down by one. Use
`x[[i]] <- value` to replace a step or append at `length(x) + 1`; use
`x[[i]] <- NULL` to remove it. Named (`$`) assignment and subset (`[`)
assignment are not supported.

## Examples

``` r
library(OmopSap)

modification <- newSapDataSourceModification(list(
  data_source_modification_type = "trim_observation_period",
  date_range = as.Date(c("2010-01-01", "2020-12-31"))
))
modification
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> • 1. trim_observation_period (all data sources)

modifications <- newSapDataSourceModification(list())
modifications
#> ── Data Source Modifications ──────────────────────────────────────────────────
#> ! No Data Source Modifications included in this study.
```
