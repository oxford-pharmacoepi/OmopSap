# Supported SAP schema versions

These are all the supported SAP schema versions, although the latest is
always recommended. See latest with
[`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md).
Use
[`changeSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/changeSapSchemaVersion.md)
to change the version of a `sap` object.

## Usage

``` r
supportedSapSchemaVersions()
```

## Value

A character vector of supported SAP schema versions, ordered from newest
to oldest.

## Examples

``` r
library(OmopSap)

supportedSapSchemaVersions()
#> [1] "0.1.0"
```
