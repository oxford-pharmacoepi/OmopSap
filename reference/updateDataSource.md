# Update a field in a SAP data source

Update a field in a SAP data source

## Usage

``` r
updateDataSource(
  sap,
  dataSourceName,
  dataSourceField,
  dataSourceValue,
  validation = "none"
)
```

## Arguments

- sap:

  An `omop_sap` object.

- dataSourceName:

  Acronym of the existing data source to update, as listed in
  `names(sap$data_sources)`.

- dataSourceField:

  Field to update, using its camelCase name: `dataSourceName`,
  `dataSourceAcronym`, `dataSourceWebsite`, `hmaEmaCatalogue`,
  `mainReferences`, `geography`, `population`,
  `healthcareSettingTypeOfData`, `dataCollectionProcess`,
  `generalRepresentativeness`, `dataSourceCoding`,
  `sourceQualityControl`, `linkage`, `mortality`, `sourceLimitations`,
  `omopMapping`, or `omopQualityControl`.

- dataSourceValue:

  New value, validated by
  [`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md).
  Character vectors in descriptive text fields are joined with newlines;
  the name, acronym, and website URLs must be single strings. Optional
  fields can be cleared with `NULL` or `NA_character_`; the name and
  acronym must remain non-empty and non-missing.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The updated `omop_sap` object. The input object is unchanged.

## Details

Updating `dataSourceAcronym` also renames the entry in
`sap$data_sources`. The collection is sorted by acronym, and duplicate
acronyms are rejected.

## See also

[`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md),
[`appendDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSource.md),
[`removeDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSource.md)

## Examples

``` r
library(OmopSap)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSources = createSapDataSource("Example data source", "EDS")
)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.

# change geography field
sap <- sap |>
  updateDataSource("EDS", "geography", "England and Wales")
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
sap$data_sources$EDS$data_collection$geography
#> [1] "England and Wales"

# change the acronym of a data source
sap <- sap |>
  updateDataSource("EDS", "dataSourceAcronym", "NEW")
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: EUPAS1000000000
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (NEW)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
