# Construct study metadata from a list

Construct study metadata from a list

## Usage

``` r
newSapStudy(x, sapSchemaVersion = currentSapSchemaVersion())
```

## Arguments

- x:

  A named list containing `study_id`, `title`, `authors`, `version`, and
  `description`. All five fields must be present and cannot contain
  `NULL` or `NA`. `study_id` and `version` must be single strings;
  `authors` may be an empty character vector. Character vectors supplied
  for `title` or `description` are collapsed with newlines, as in
  [`createSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapStudy.md).

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

## Value

An object of class `omop_sap_study`.
