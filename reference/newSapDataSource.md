# Create a Data Source Description

This is a low level constructor, please use
[`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
for a user friendly `omop_sap_data_source` constructor.

## Usage

``` r
newSapDataSource(x, sapSchemaVersion = currentSapSchemaVersion())
```

## Arguments

- x:

  A description of a data source, a list of descriptions, or an existing
  `omop_sap_data_source` collection. Each description contains
  `administrative_details`, `data_collection`, and
  `omop_standardisation` lists. The name and acronym are required;
  omitted optional fields are stored as `NA_character_`. Input list
  names are ignored: the collection is named and sorted by the validated
  data source acronyms, which must be unique.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

## Value

An object of class `omop_sap_data_source`.

## Examples

``` r
library(OmopSap)

source <- newSapDataSource(list(
  administrative_details = list(
    data_source_name = "Example data source",
    data_source_acronym = "EDS"
  ),
  data_collection = list(
    geography = "United Kingdom",
    population = "Adults registered in participating practices",
    healthcare_setting_type_of_data = "Electronic health records",
    data_collection_process = "Data are captured during routine care.",
    general_representativeness = "Representative of participating practices.",
    data_source_coding = "Clinical events are recorded using source codes.",
    source_quality_control = "Source data are checked before release.",
    linkage = "No external linkage is included.",
    mortality = "Deaths are captured from primary care records.",
    source_limitations = "Information recorded outside participating practices may be incomplete."
  ),
  omop_standardisation = list(
    omop_mapping = "Source data are mapped to the OMOP CDM.",
    omop_quality_control = "Mapped data are checked using OMOP quality checks."
  )
))
source
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)

sources <- newSapDataSource(list(
  list(
    administrative_details = list(
      data_source_name = "Test 1",
      data_source_acronym = "T1"
    ),
    data_collection = list(),
    omop_standardisation = list()
  ),
  list(
    administrative_details = list(
      data_source_name = "Test 2",
      data_source_acronym = "T2"
    ),
    data_collection = list(),
    omop_standardisation = list()
  )
))
sources
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Test 1 (T1)
#> • Test 2 (T2)
```
