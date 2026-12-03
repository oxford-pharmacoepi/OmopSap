# Data source descriptions

``` r

library(OmopSap)
```

Data source descriptions record which databases will contribute to a
study, how their data are collected, and how they are standardised to
the OMOP Common Data Model. They describe the sources; they do not
contain database connections.

## Describe a source

[`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
creates a collection containing one description. The full name and
acronym are required. The acronym identifies the source within the SAP
and must be unique.

``` r

source <- createSapDataSource(
  dataSourceName = "Example Primary Care Database",
  dataSourceAcronym = "EPCD",
  geography = "United Kingdom",
  population = "People registered in participating primary care practices.",
  healthcareSettingTypeOfData = "Primary care electronic health records",
  dataCollectionProcess = c(
    "Clinical information is recorded during routine care.",
    "Participating practices contribute data to regular releases."
  ),
  mortality = "Deaths recorded in primary care.",
  sourceLimitations = "Care outside participating practices may be incomplete.",
  omopMapping = "Mapped to OMOP CDM version 5.4 and standard vocabularies.",
  omopQualityControl = "Data quality checks are reviewed for each release."
)
```

``` r

source
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example Primary Care Database (EPCD)
```

## Available fields

The fields are grouped into three stored sections. All constructor
arguments below have a default of `NULL` except `dataSourceName` and
`dataSourceAcronym`. Omitted optional fields are stored as
`NA_character_`.

### Administrative details

| Argument | What to document |
|:---|:---|
| `dataSourceName` | Full source name; required, one non-empty string |
| `dataSourceAcronym` | Unique source acronym; required, one non-empty string |
| `dataSourceWebsite` | Source website URL; one string |
| `hmaEmaCatalogue` | Source entry URL in the HMA-EMA Catalogues; one string |
| `mainReferences` | Publications describing the source |

### Data collection

| Argument | What to document |
|:---|:---|
| `geography` | Geographic coverage |
| `population` | Population covered |
| `healthcareSettingTypeOfData` | Healthcare settings and types of records |
| `dataCollectionProcess` | How source data are captured and processed |
| `generalRepresentativeness` | Representativeness of the source population |
| `dataSourceCoding` | Coding systems used before OMOP standardisation |
| `sourceQualityControl` | Checks applied to the source data |
| `linkage` | Available linkages and restrictions |
| `mortality` | Capture and validation of deaths |
| `sourceLimitations` | Known limitations and gaps in coverage |

### OMOP standardisation

| Argument             | What to document                                  |
|:---------------------|:--------------------------------------------------|
| `omopMapping`        | Mapping to the OMOP CDM and standard vocabularies |
| `omopQualityControl` | Checks applied after OMOP mapping                 |

Descriptive text fields accept character vectors, which are joined with
newlines. The name, acronym, and URL fields accept one string. Optional
fields can also be supplied as `NA_character_`.

## Combine and inspect sources

Combine descriptions with [`c()`](https://rdrr.io/r/base/c.html) and
pass them through `dataSources` when creating the SAP. Collections are
named and sorted by acronym; duplicate acronyms are rejected.

``` r

secondSource <- createSapDataSource(
  dataSourceName = "Example Hospital Database",
  dataSourceAcronym = "EHD",
  healthcareSettingTypeOfData = "Hospital admissions"
)

sap <- createSap(
  study = createSapStudy("EUPAS1000000000"),
  dataSources = c(source, secondSource)
)

names(sap$data_sources)
#> [1] "EHD"  "EPCD"
sap$data_sources$EPCD$data_collection$population
#> [1] "People registered in participating primary care practices."
```

Stored sections are `administrative_details`, `data_collection`, and
`omop_standardisation`; their field names use snake case. For example,
`dataSourceName` is stored in
`sap$data_sources$EPCD$administrative_details$data_source_name`.

## Edit a SAP’s sources

[`updateDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSource.md)
selects the existing source by acronym and the field by its constructor
argument name. It returns an updated SAP.

``` r

sap <- sap |>
  updateDataSource("EPCD", "geography", "England and Wales") |>
  updateDataSource("EPCD", "mainReferences", "Source description, 2026.")

sap$data_sources$EPCD$data_collection$geography
#> [1] "England and Wales"
```

Use `NULL` or `NA_character_` to clear an optional field. Changing
`dataSourceAcronym` also changes the collection entry’s name. References
to that acronym in modifications or analyses need to be updated
separately;
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
reports references to undefined sources.

Append a new description or remove a source by acronym:

``` r

sap <- sap |>
  appendDataSource(createSapDataSource(
    dataSourceName = "Example Linked Database",
    dataSourceAcronym = "ELD"
  )) |>
  removeDataSource("EHD")

names(sap$data_sources)
#> [1] "ELD"  "EPCD"
checkSap(sap, validation = "error")
```

The editing functions default to `validation = "none"` for
cross-component checks while you work. Their public inputs are still
validated.

## Construct descriptions from lists

Use
[`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md)
when the three sections already exist as lists. The name and acronym are
required; the other fields can be omitted.

``` r

newSapDataSource(list(
  administrative_details = list(
    data_source_name = "Example Primary Care Database",
    data_source_acronym = "EPCD"
  ),
  data_collection = list(geography = "United Kingdom"),
  omop_standardisation = list()
))
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example Primary Care Database (EPCD)
```

For source-specific preparation steps, see [Data source
modifications](https://oxford-pharmacoepi.github.io/shinySAP/articles/data-source-modifications.md).
