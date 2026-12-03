# Construct an ordered collection of cohort inclusion criteria

Construct inclusion criteria from lists. Use
[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
to create a criterion with named arguments and see the parameter tables
for each type. `sapTypeInfo("cohort_inclusion", "require_age")` shows
the inputs for one type; omit the type to list all available inclusion
types.

## Usage

``` r
newSapCohortInclusion(x, sapSchemaVersion = currentSapSchemaVersion())
```

## Arguments

- x:

  A named inclusion list, a list of inclusion lists, or an
  `omop_sap_cohort_inclusion` collection. Each inclusion contains
  `inclusion_type` and the parameters declared for its type in
  `cohort_inclusion.csv`. Camel case parameter names are accepted and
  stored in snake case. Omitted parameters use their defaults from the
  CSV.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

## Value

An `omop_sap_cohort_inclusion` collection.

## Details

Criteria are stored in their supplied order, without names. Their
identifiers are their positions: `x[[1]]` is the first criterion.
Removing a criterion shifts subsequent positions down by one. An empty
list means no criteria.

## See also

[`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)

## Examples

``` r
library(OmopSap)

inclusions <- newSapCohortInclusion(list(
  inclusion_type = "require_age", age_range = c(18, 65)
))
inclusions
#> ── Cohort Inclusion Criteria ──────────────────────────────────────────────────
#> • 1. require_age
```
