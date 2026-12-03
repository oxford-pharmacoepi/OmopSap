# Create a structured Statistical Analysis Plan

This is a low-level constructor, please use
[`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md)
for a user friendly constructor.

## Usage

``` r
newSap(x, sapSchemaVersion = currentSapSchemaVersion(), validation = "message")
```

## Arguments

- x:

  A named R list containing the SAP fields.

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

An object of class `omop_sap`.
