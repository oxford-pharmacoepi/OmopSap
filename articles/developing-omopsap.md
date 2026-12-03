# Extending OmopSap

``` r

library(OmopSap)
```

The CSV files in `data-raw/` define the fields, available types,
defaults, and input descriptions used by the programmatic API. This
guide explains how to extend those definitions from a checkout of the
package repository.

A new analysis or cohort type can usually reuse the existing
constructors and editing functions. Adding a new input representation,
an entirely new component, or support in the Shiny app also needs R
code. A CSV definition describes what is stored in a SAP; it does not
implement the operation on a database.

## Find the relevant definitions

Definitions are grouped by SAP schema version. The current version and
all supported versions can be inspected with:

``` r

currentSapSchemaVersion()
#> [1] "0.1.0"
supportedSapSchemaVersions()
#> [1] "0.1.0"
```

For schema version `0.1.0`, the source files are in `data-raw/v0.1.0/`:

| File | Defines |
|----|----|
| `schema.csv` | Component names, their classes, and their CSV files. |
| `types.csv` | Available cohort, inclusion, analysis, codelist, and modification types. |
| `sap.csv` | The fields of the complete SAP. |
| `study.csv` | Study metadata. |
| `data_source.csv` | Data source sections and their descriptive fields. |
| `codelist.csv` | The type and content fields of a prepared codelist. |
| `cohort.csv` | The base cohort and ordered inclusion collection. |
| `base_cohort.csv` | Parameters for each base cohort type. |
| `cohort_inclusion.csv` | Parameters for each inclusion type. |
| `analysis.csv` | Parameters for each analysis type. |
| `data_source_modifications.csv` | Parameters for each data source modification type. |

`data-raw/sysdata.R` reads these files and creates `R/sysdata.rda`. The
installed package reads the resulting internal data, rather than the CSV
files. Editing a CSV therefore takes effect only after rebuilding the
internal data and reloading the package.

## Understand the two kinds of type

`types.csv` has five columns:

| Column | Meaning |
|----|----|
| `object` | The family, such as `analysis`, `cohort`, or `cohort_inclusion`. |
| `type_id` | The identifier supplied to `analysisType`, `cohortType`, or the equivalent argument. |
| `label` | A short readable label used when listing types. |
| `package` | The package associated with the operation, or `NA`. |
| `fn` | The associated function name, or `NA`. |

The `package` and `fn` columns record the intended implementation. They
do not cause OmopSap to call that function.

`analysis.csv`, `base_cohort.csv`, and `cohort_inclusion.csv` use a
common five-column layout:

| Column | Meaning |
|----|----|
| `argument` | The stored field name, in snake case. |
| `type` | The input validator and representation, such as `logical1` or `cohort_names`. |
| `type_id` | The operation this argument belongs to; `NA` means it is common to every type in the file. |
| `default` | An R expression for an omitted argument; an empty cell means it is required. |
| `description` | A short explanation of the input, including units or choices where useful. |

For example, in `base_cohort.csv`, `concept_set` has
`type = codelist_name` and `type_id = concept`. The first controls its
validation and reference checking; the second makes it an argument of
concept cohorts.

Use a separate row for each applicable `type_id`. Do not put a
comma-separated list of type identifiers in one cell. An argument must
occur only once among the rows selected for a particular type, including
the common rows.

Public type-specific arguments accept camel case and snake case:
`conceptSet` and `concept_set` both become `concept_set` in the stored
object. Use camel case in user-facing examples, and snake case in the
canonical field definitions. The `analysisName` argument of
[`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
and the `cohortName` argument of
[`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
identify collection entries; they are not stored parameter fields in
those components. Another component can have a similarly named reference
parameter, as in the `cohort_counts` example below.

## Choose input types and defaults

Reuse an existing input type whenever its meaning matches the new
argument.
[`?sapTypeInfo`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
describes the available input types, and the public helper shows how
they appear to users:

``` r

sapTypeInfo("cohort_inclusion", "require_age")
#> ── Cohort Inclusion Types = require_age [schema version: 0.1.0] ───────────────
#> createSapCohortInclusion(inclusionType = "require_age", ...)
#> 
#> • ageRange [interval] -Required-
#>   Age range in years.
#> • indexDate [character1] = "cohort_start_date"
#>   Date column used to calculate age.
#> • atFirst [logical1] = FALSE
#>   Apply only at each subject's first cohort entry.
```

Use reference types for names that point to another SAP component:

| Input type | Value | Checked against |
|----|----|----|
| `source_names` | Unique data source acronyms; [`character()`](https://rdrr.io/r/base/character.html) means all. | `sap$data_sources` |
| `cohort_name` | One cohort name. | `sap$cohorts` |
| `cohort_names` | One or more unique cohort names. | `sap$cohorts` |
| `codelist_name` | One codelist name. | `sap$codelists` |

Constructors check the shape of these inputs.
[`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
checks whether the names exist after the components are assembled.
Choosing `cohort_names` instead of a generic character type makes that
reference check available automatically for analyses, cohort base
parameters, and inclusion criteria. Modification parameters can use the
same reference types. The `type_id` column does not declare a reference.

Defaults distinguish omission from an explicitly nullable argument:

| Value in the `default` column | Meaning |
|----|----|
| An empty cell | The caller must supply the argument. |
| `NULL` | Omission supplies `NULL`; explicitly supplying `NULL` is also accepted. |
| `TRUE`, `0`, or `365` | Omission supplies that logical or numeric value. |
| [`character()`](https://rdrr.io/r/base/character.html) or [`list()`](https://rdrr.io/r/base/list.html) | Omission supplies an empty vector or list. |
| `c(0, Inf)` | Omission supplies an interval with an infinite upper bound. |
| `as.Date(c(NA, NA))` | Omission supplies two open date bounds. |
| `"cohort_start_date"` | Omission supplies a character string. |

The examples in the first column are R expressions as seen after reading
the CSV. CSV quoting still applies. For example, these are valid rows:

``` csv
argument,type,type_id,default,description
index_date,character1,require_age,"""cohort_start_date""",Date column used to calculate age.
time_at_risk,interval,denominator,"c(0, Inf)",Time at risk in days.
```

An empty default does not mean `NULL`, and writing an unquoted word such
as `cohort_start_date` does not create a string default. An R expression
must return a value accepted by its input type. Only the literal
expression `NULL` marks an argument as nullable in the shared
validation.

Defaults are evaluated when `data-raw/sysdata.R` is sourced, using the
base R environment. Keep them to constants and simple base R
expressions. These are trusted package definitions, rather than
expressions read from an imported SAP.

Type selectors (`cohortType`, `inclusionType`, and `analysisType`) must
still be supplied: the type is selected before parameter defaults are
filled. Convenience constructors also supply their own common argument
defaults, such as `createSapAnalysis(dataSourceName = character())`.
Changing a common CSV default does not override a value supplied by the
constructor, so review its R code when changing these defaults.

## Add an analysis type

Suppose a future consumer of the SAP will support an analysis called
`cohort_counts`. The following edits would make that specification
available through the programmatic API. This is a proposed extension
used for illustration; `cohort_counts` is not included in the current
package.

Add a row to `types.csv`:

``` csv
analysis,cohort_counts,Cohort counts,NA,NA
```

Add the type-specific fields to `analysis.csv`, keeping its existing
header and common rows:

``` csv
cohort_name,cohort_names,cohort_counts,,Names of cohorts to count.
include_empty,logical1,cohort_counts,TRUE,Include cohorts with no subjects.
```

The existing common fields already supply `analysis_type` and
`data_source_name`. Do not repeat them for the new type. After
rebuilding and reloading the package, the same public functions can
discover and construct the new specification:

``` r

sapTypeInfo("analysis", "cohort_counts")

counts <- createSapAnalysis(
  analysisName = "population_counts",
  analysisType = "cohort_counts",
  cohortName = "population"
)
```

The omitted `includeEmpty` argument becomes `TRUE`.
[`updateAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md),
[`appendAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md),
and
[`removeAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
use the existing named collection. The CSV change does not provide code
to calculate counts.

## Add a cohort or inclusion type

Follow the same pattern for a new base cohort: register it in
`types.csv` with `object = cohort`, and add its fields to
`base_cohort.csv`. A type without extra parameters needs only its
registration, as with the existing death cohort. `cohort.csv` describes
the wrapper containing `base_cohort` and `inclusions`; it is not the
place for type-specific base parameters.

For a proposed `require_prior_observation` inclusion, register:

``` csv
cohort_inclusion,require_prior_observation,Require prior observation,NA,NA
```

Then add these rows to `cohort_inclusion.csv`:

``` csv
days_prior_observation,positive_integer,require_prior_observation,365,Minimum prior observation days.
index_date,character1,require_prior_observation,"""cohort_start_date""",Date column used to assess observation.
```

After a rebuild, the existing inclusion constructors and editing
functions can store this criterion. Its consumer still needs to
implement the operation. Inclusions remain an ordered collection
identified by position; registering a type does not introduce names for
individual criteria.

## Add a data source modification

Modifications currently have a different CSV layout:

| Column        | Meaning                                                    |
|---------------|------------------------------------------------------------|
| `type`        | The modification identifier, matching `types.csv$type_id`. |
| `parameter`   | The parameter name; the existing file uses camel case.     |
| `value`       | The input type used to validate the parameter.             |
| `description` | A short explanation of the parameter.                      |

For example, a proposed `retain_tables` modification could be registered
in `types.csv` as:

``` csv
data_source_modification,retain_tables,Retain clinical tables,NA,NA
```

Its parameter row in `data_source_modifications.csv` would be:

``` csv
retain_tables,table,omop_tables,OMOP clinical tables to retain.
```

This reuses the existing `omop_tables` validator. The common
`modificationType` and `dataSourceName` arguments are supplied by the
constructor; omit them from the parameter CSV. Parameter names are
converted to snake case for storage.

Every type-specific modification parameter is currently required. Adding
a `default` column alone would not change that behavior: defaults for
modifications need corresponding support in the R validation code. The
common `dataSourceName` argument already defaults to
[`character()`](https://rdrr.io/r/base/character.html), meaning all data
sources.

Modifications are stored in their supplied order and edited by position.
Keep that order in any new conversion or processing code.

## Know when R code is needed

Adding fields to `analysis.csv`, `base_cohort.csv`, or
`cohort_inclusion.csv` usually needs no constructor changes when they
use existing input types. Some changes have a broader scope:

- **A new input type:** add its validator and register it in
  `validationFunction()` in `R/validate.R`. If it is a new reference
  type, extend the target mapping in `R/sap_problems.R`. Describe its
  accepted values in the
  [`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
  documentation.
- **A new JSON representation:** update the matching import and export
  conversions in `R/sap_import_export.R`. Existing scalar and supported
  vector, date, interval, and strata types already have their
  conversions. A new list or vector type needs an explicit round-trip
  review, even if its validator is straightforward.
- **A study or data source field:** update the relevant CSV and the
  explicit arguments and assembly in
  [`createSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapStudy.md)
  or
  [`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md).
  Data source fields also belong to a `section` and declare `required`
  and `min_characters` values in their existing CSV layout.
- **A new codelist representation:** update the upstream-object
  preparation and reconstruction paths in `R/sap_codelist.R` and
  `R/sap_import_export.R`. Registering a name in `types.csv` does not
  teach these paths how to convert it.
- **A whole new SAP component:** register its file and class in
  `schema.csv`, add its field to `sap.csv`, and implement its
  constructor and shared value validator. Integrate it into
  [`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md),
  import/export, printing, shared argument documentation, and reference
  checking where applicable. The registry does not generate that public
  API.

Keep public argument documentation shared through
`R/documentationHelpers.R` where the same argument has the same meaning.
Type-specific parameter tables in the function help are generated from
the CSV files, as is the information shown by
[`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md).

The Shiny app in `inst/app/` has separate templates and an older
component interface. CSV changes do not automatically add working
controls or execution support there. App support requires a separate
update and validation against the current programmatic API.

## Rebuild, document, and check

Run the following from the repository root after editing the source CSV
files. These commands are shown rather than run when this vignette is
built:

``` r

library(OmopSap)
library(devtools)

source("data-raw/sysdata.R")
load_all()
document()

test()
build_vignettes()
check()
```

Include the rebuilt `R/sysdata.rda` and generated documentation with the
CSV change. Check
[`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
and the relevant constructor’s help page to confirm that the identifier,
arguments, descriptions, and defaults agree.

For the proposed analysis above, an example public workflow to check
after the edit is:

``` r

sap <- createSap(
  study = createSapStudy("EUPAS00000000"),
  cohorts = createSapCohort("population", "denominator"),
  analyses = createSapAnalysis(
    analysisName = "population_counts",
    analysisType = "cohort_counts",
    cohortName = "population"
  ),
  validation = "error"
)

path <- tempfile("OmopSap-extension-")
file <- exportSap(sap, path = path, validation = "error")
importedSap <- importSap(file, validation = "error")
checkSap(importedSap, validation = "error")
importedSap$analyses
unlink(path, recursive = TRUE)
```

Exercise the public constructor, editing behavior, reference checking,
and JSON round trip for the new behavior. Add focused tests of those
public outcomes where needed, rather than testing internal helpers or
invented malformed schema states.

Import reads the schema version stored in the JSON file. When adding a
new version directory, retain definitions for versions the package still
supports and check version handling through every constructor and JSON
conversion. Data source modification constructors currently use the
latest definitions, so retaining older CSV directories alone does not
provide version-specific modification validation.

[`changeSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/changeSapSchemaVersion.md)
currently accepts the existing version only; migrations between
different versions need an implementation before they can be offered to
users.
