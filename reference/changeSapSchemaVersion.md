# Change the SAP schema version

Change the SAP schema version

## Usage

``` r
changeSapSchemaVersion(
  sap,
  sapSchemaVersion = currentSapSchemaVersion(),
  validation = "none"
)
```

## Arguments

- sap:

  An `omop_sap` object.

- sapSchemaVersion:

  SAP schema version, supplied as a single string from
  [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md).
  The default is
  [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

The original `omop_sap` object when its version already matches.
Migrations between different schema versions are not yet implemented.
