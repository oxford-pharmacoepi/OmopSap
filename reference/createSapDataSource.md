# Create a SAP data source from descriptive fields

Create a SAP data source from descriptive fields

## Usage

``` r
createSapDataSource(
  dataSourceName,
  dataSourceAcronym,
  dataSourceWebsite = NULL,
  hmaEmaCatalogue = NULL,
  mainReferences = NULL,
  geography = NULL,
  population = NULL,
  healthcareSettingTypeOfData = NULL,
  dataCollectionProcess = NULL,
  generalRepresentativeness = NULL,
  dataSourceCoding = NULL,
  sourceQualityControl = NULL,
  linkage = NULL,
  mortality = NULL,
  sourceLimitations = NULL,
  omopQualityControl = NULL,
  omopMapping = NULL
)
```

## Arguments

- dataSourceName:

  Full name of the data source. Required, non-empty single character
  string.

- dataSourceAcronym:

  Acronym identifying the data source. Required, non-empty single
  character string. Acronyms must be unique when combining sources.

- dataSourceWebsite:

  URL of the data source's website.

- hmaEmaCatalogue:

  URL of the data source's entry in the HMA-EMA Catalogues of real-world
  data sources and studies.

- mainReferences:

  Bibliographic references describing the data source.

- geography:

  Geographic coverage of the data source.

- population:

  Description of the population covered by the data source.

- healthcareSettingTypeOfData:

  Healthcare settings and types of data recorded, such as primary care
  electronic health records.

- dataCollectionProcess:

  How the source data are collected and processed.

- generalRepresentativeness:

  Representativeness of the source population relative to the population
  of interest.

- dataSourceCoding:

  Coding systems used in the source data before OMOP standardisation.

- sourceQualityControl:

  Quality checks applied to the source data before OMOP standardisation.

- linkage:

  Available linkages to other data sources and any restrictions.

- mortality:

  How deaths are captured and validated in the source data.

- sourceLimitations:

  Known limitations of the source data and coverage.

- omopQualityControl:

  Quality checks applied after mapping to the OMOP Common Data Model
  (CDM).

- omopMapping:

  Description of the mapping to the OMOP CDM and standard vocabularies,
  including relevant versions and mapping decisions.

## Value

An object of class `omop_sap_data_source` containing one description,
named by `dataSourceAcronym`. It can be passed to
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md)
as `dataSources` or combined with other sources using
[`c()`](https://rdrr.io/r/base/c.html).

## Details

The name, acronym, and website URLs must be single character strings.
Other descriptive fields accept character vectors, collapsed into a
single string separated by newlines by
[`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md).
Optional arguments default to `NULL` and are stored as `NA_character_`;
they may also be supplied as `NA_character_`.

## See also

[`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md)
for constructing a collection from lists.

## Examples

``` r
library(OmopSap)

source1 <- createSapDataSource(
  dataSourceName = "Example data source",
  dataSourceAcronym = "EDS",
  geography = "United Kingdom",
  healthcareSettingTypeOfData = "Primary care electronic health records",
  sourceLimitations = "Care outside participating practices may be incomplete.",
  omopMapping = "Mapped to OMOP CDM v5.4 and standard vocabularies."
)
source1
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)

source2 <- createSapDataSource(
  dataSourceName = "Example data source 2",
  dataSourceAcronym = "EDS2"
)
source2
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source 2 (EDS2)

sources <- c(source1, source2)
sources
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example data source (EDS)
#> • Example data source 2 (EDS2)

sap <- createSap(
  study = createSapStudy(studyId = "EUPAS1000000000"),
  dataSources = sources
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
#> • Example data source 2 (EDS2)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```
