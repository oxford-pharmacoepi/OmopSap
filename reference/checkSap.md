# Check references between SAP components

Check that referenced data sources, cohorts, and codelists are defined
in the SAP. Component constructors validate individual inputs; this
function checks the references between those components after they have
been assembled.

## Usage

``` r
checkSap(sap, validation = "message")
```

## Arguments

- sap:

  An `omop_sap` object.

- validation:

  Reference checking and reporting: `"none"` skips reference checks,
  `"silent"` checks without output, `"message"` displays the results,
  `"warning"` warns about problems, and `"error"` stops if problems are
  found. Constructors and editing functions always validate individual
  fields and values, regardless of this option.

## Value

Invisibly, a tibble with `path` and `message`, containing one row for
each missing reference. A SAP without missing references returns zero
rows with the same columns. With `validation = "none"`, reference checks
are skipped and an empty tibble is returned.

## Details

References are identified by their input types in the component CSV
files. Data source acronyms are checked in modifications and analyses.
Cohort and codelist names are checked in cohort base parameters,
inclusion criteria, and analyses wherever their input types declare a
reference. Empty data source selections mean all data sources; optional
`NULL` references are skipped.

## Examples

``` r
library(OmopSap)
library(omopgenerics)

sap <- createSap(
  study = createSapStudy("EUPAS00000000"),
  cohorts = createSapCohort("cases", "concept", conceptSet = "diabetes"),
  validation = "none"
)
checkSap(sap)
#> ℹ 1 problem found:
#> • Cohort cases has an undefined codelist (diabetes).

sap <- appendCodelist(sap, newCodelist(list(diabetes = 201826L)))
checkSap(sap)
#> ✔ No problems detected in SAP.
```
