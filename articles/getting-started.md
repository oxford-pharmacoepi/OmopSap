# Creating a SAP programmatically

``` r

library(OmopSap)
library(omopgenerics)
library(dplyr)
```

A Statistical Analysis Plan (SAP) describes a study before its analyses
are run. **OmopSap** can be used to create the SAP and embed it into an
R object from assembled components. The SAP can be exported (and
imported) as a JSON file. This guide creates a complete example.

The example describes an incidence study of diabetes in a fictional
primary care database. Its codelist is deliberately small to illustrate
the API; replace it with a reviewed codelists and definition for your
study.

## The components of a SAP

| Component | What it contains | How entries are identified |
|----|----|----|
| [Study](https://oxford-pharmacoepi.github.io/OmopSap/articles/study.md) | Metadata of the study: study id, title, authors, version, description, … | One study per SAP |
| [Data sources](https://oxford-pharmacoepi.github.io/OmopSap/articles/data-sources.md) | Data Source descriptions | Unique acronyms |
| [Data source modifications](https://oxford-pharmacoepi.github.io/OmopSap/articles/data-source-modifications.md) | Preparatory changes to selected sources | Ordered positions starting at 1 |
| [Codelists](https://oxford-pharmacoepi.github.io/OmopSap/articles/codelists.md) | List of concept IDs or concept set expressions | Unique codelist names |
| [Cohorts](https://oxford-pharmacoepi.github.io/OmopSap/articles/cohorts.md) | One base definition and optional inclusion criteria | Unique cohort names; inclusions are ordered |
| [Analyses](https://oxford-pharmacoepi.github.io/OmopSap/articles/analyses.md) | Analysis type, cohort references, and settings | Unique analysis names |

Only study metadata is required to start a SAP. Other components can be
added as the protocol develops:

``` r

sap <- createSap(study = createSapStudy(studyId = "SAP-EXAMPLE"))
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: SAP-EXAMPLE
#> • Title: ─
#> • Authors: ─
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> ! No Data Sources included in this study.
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> ℹ No codelists included in this study.
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> ℹ No cohorts included in this study.
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> ℹ No analyses included in this study.
```

The sections below construct each component separately and then combine
them.

## Describe the study and its data sources

Use
[`createSapStudy()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/createSapStudy.md)
to record the study metadata. The study identifier is separate from its
title and version.

``` r

study <- createSapStudy(
  studyId = "SAP-EXAMPLE",
  title = "Incidence of recorded diabetes",
  authors = c("First author", "Second author"),
  version = "1.0.0",
  description = c(
    "Describe incident recorded diabetes among adults.",
    "Report annual estimates in the participating data sources."
  )
)
#> ℹ `description` can only be length 1, collapsed using `\n`.
```

Each data source needs a full name and an acronym. The acronym is the
key used by modifications and analyses when selecting data sources.

``` r

sources <- createSapDataSource(
  dataSourceName = "Example primary care database",
  dataSourceAcronym = "EDS",
  geography = "United Kingdom",
  population = "Adults registered at participating practices",
  healthcareSettingTypeOfData = "Primary care electronic health records",
  omopMapping = "Mapped to OMOP CDM v5.4."
)
```

Combine multiple sources with `c(source1, source2)`. Their acronyms must
be unique. Optional descriptive fields can be filled in later.

## Define preparatory modifications

Data source modifications form an ordered list of steps. Here we
restrict the observation period to the study dates:

``` r

modifications <- createSapDataSourceModification(
  modificationType = "trim_observation_period",
  dataSourceName = "EDS",
  dateRange = as.Date(c("2020-01-01", "2024-12-31"))
)
```

`dataSourceName = character()`, the default, selects all defined data
sources. To combine steps, use `c(step1, step2)` in the intended order.
Positions are preserved because changing their order can change the
result.

## Supply codelists

Codelists are defined by **omopgenerics**. Pass an object made by its
constructors to OmopSap:

``` r

codelists <- newCodelist(list(
  diabetes = 201826L
))
```

The names inside the codelist object become the names in the SAP.
Objects created with
[`newCodelistWithDetails()`](https://darwin-eu.github.io/omopgenerics/reference/newCodelistWithDetails.html)
and
[`newConceptSetExpression()`](https://darwin-eu.github.io/omopgenerics/reference/newConceptSetExpression.html)
are also supported. See the [codelist
guide](https://oxford-pharmacoepi.github.io/OmopSap/articles/codelists.md)
for mixing these representations.

## Define cohorts and inclusions

Each cohort has exactly one base definition, chosen using `cohortType`,
and zero or more ordered inclusion criteria. Use
[`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/sapTypeInfo.md)
to discover the available types and their arguments:

``` r

sapTypeInfo("cohort")
#> ── Cohort Types [schema version: 0.1.0] ───────────────────────────────────────
#> • denominator: Denominator
#> • target_denominator: Target denominator
#> • concept: Concept cohort
#> • death: Death cohort
#> ℹ Supply a type to see its arguments, e.g. `sapTypeInfo("cohort",
#>   "denominator")`.
sapTypeInfo("cohort", "concept")
#> ── Cohort Types = concept [schema version: 0.1.0] ─────────────────────────────
#> createSapCohort(cohortName, cohortType = "concept", inclusions = list(), ...)
#> 
#> • conceptSet [codelist_name] -Required-
#>   Name of a codelist in the SAP.
#> • exit [cohort_exit] = "event_end_date"
#>   Exit date: `event_end_date` or `event_start_date`.
#> • overlap [cohort_overlap] = "merge"
#>   Handle overlapping entries: `merge` or `extend`.
#> • useRecordsBeforeObservation [logical1] = FALSE
#>   Include records before observation starts.
```

Create an adult denominator population with at least one year of prior
observation:

``` r

population <- createSapCohort(
  cohortName = "population",
  cohortType = "denominator",
  cohortDateRange = as.Date(c("2020-01-01", "2024-12-31")),
  ageGroup = list(c(18, 150)),
  daysPriorObservation = 365
)
```

Create a concept cohort that refers to the codelist by name. Its
inclusion criterion restricts age at the first cohort entry:

``` r

adult <- createSapCohortInclusion(
  inclusionType = "require_age",
  ageRange = c(18, 150),
  indexDate = "cohort_start_date",
  atFirst = TRUE
)

cases <- createSapCohort(
  cohortName = "cases",
  cohortType = "concept",
  conceptSet = "diabetes",
  exit = "event_start_date",
  inclusions = adult
)

cohorts <- c(population, cases)
```

`"diabetes"` identifies a codelist; `"population"` and `"cases"`
identify cohorts. These are separate collections, each with unique
names. Named collections are sorted by name; inclusion criteria retain
their supplied order.

## Specify analyses

An analysis has a unique name and an `analysisType`. Its other arguments
depend on that type. For example, an incidence analysis refers to
denominator and outcome cohorts by their SAP names:

``` r

analyses <- createSapAnalysis(
  analysisName = "diabetes_incidence",
  analysisType = "incidence",
  dataSourceName = "EDS",
  denominatorCohortName = "population",
  outcomeCohortName = "cases",
  interval = "years",
  washout = 365
)
```

Cohort reference arguments in analyses accept one or more names, for
example `outcomeCohortName = c("cases", "other_outcome")`, provided
those cohorts are defined in the assembled plan.
`dataSourceName = character()` selects all sources. See the [analysis
guide](https://oxford-pharmacoepi.github.io/OmopSap/articles/analyses.md)
for every supported type.

Omitted type-specific arguments receive the defaults shown by
`sapTypeInfo("analysis", "incidence")`. An argument marked **Required**
must be supplied; a default of `NULL` is an optional value stored as
`NULL`.

## Assemble and inspect the plan

Pass the components to
[`createSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/createSap.md):

``` r

sap <- createSap(
  study = study,
  dataSources = sources,
  dataSourceModifications = modifications,
  codelists = codelists,
  cohorts = cohorts,
  analyses = analyses
)
#> ✔ No problems detected in SAP.
sap
#> ── OMOP Study metadata ────────────────────────────────────────────────────────
#> • Study ID: SAP-EXAMPLE
#> • Title: Incidence of recorded diabetes
#> • Authors: First author & Second author
#> • Version: ‘1.0.0’
#> ── Data Sources ───────────────────────────────────────────────────────────────
#> • Example primary care database (EDS)
#> ── OMOP Codelists ─────────────────────────────────────────────────────────────
#> • 1 Codelists:
#>  - diabetes
#> ── OMOP Cohorts ───────────────────────────────────────────────────────────────
#> • cases: concept, 1 inclusion criteria
#> • population: denominator, 0 inclusion criteria
#> ── OMOP Analyses ──────────────────────────────────────────────────────────────
#> • diabetes_incidence: incidence
```

The result is an `omop_sap` object. Read individual definitions with `$`
or `[[`:

``` r

sap$cohorts$cases$base_cohort
#> $cohort_type
#> [1] "concept"
#> 
#> $concept_set
#> [1] "diabetes"
#> 
#> $exit
#> [1] "event_start_date"
#> 
#> $overlap
#> [1] "merge"
#> 
#> $use_records_before_observation
#> [1] FALSE
sap$cohorts$cases$inclusions[[1]]
#> $inclusion_type
#> [1] "require_age"
#> 
#> $age_range
#> [1]  18 150
#> 
#> $index_date
#> [1] "cohort_start_date"
#> 
#> $at_first
#> [1] TRUE
sap$analyses$diabetes_incidence$washout
#> [1] 365
```

Convenience constructors accept camel case arguments. Cohort, inclusion,
modification, and analysis parameters supplied through `...` also accept
snake case; stored fields use snake case. The `newSap*()` constructors
are available when constructing components from lists.

Unused labels on parameter vectors and grouping lists are removed during
construction. Collection names still identify data sources, codelists,
cohorts, and analyses.

The object records a specification. These calls do not execute the
modifications, generate cohorts, or calculate estimates.

## Edit a plan

Editing functions return the updated SAP, so assign the result back to
an object. Updates retain unspecified fields. For example:

``` r

sap <- sap |>
  updateStudy("title", "Annual incidence of recorded diabetes") |>
  updateDataSource("EDS", "geography", c("England", "Wales")) |>
  updateCohort("population", daysPriorObservation = 730) |>
  updateAnalysis("diabetes_incidence", washout = 730)
#> ℹ `geography` can only be length 1, collapsed using `\n`.
```

Use the corresponding `append*()` and `remove*()` functions to add or
remove entries. Cohorts and analyses are selected by name; modifications
and cohort inclusions are selected by position. The component guides
show these operations in detail, including what happens when a type
changes.

Names are references, so changing or removing a name does not rewrite
the other components that use it. Check the assembled plan after a
sequence of edits.

## Check references

Constructors always validate individual fields and values. Reference
checks are separate:
[`checkSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/checkSap.md)
verifies that referenced source acronyms, codelists, and cohorts exist
in the SAP.

``` r

problems <- checkSap(sap, validation = "silent")
problems
#> # A tibble: 0 × 2
#> # ℹ 2 variables: path <chr>, message <chr>
```

The returned tibble has `path` and `message` columns and one row per
missing reference. It is returned invisibly, so assign it to inspect or
filter the results. A plan without missing references returns zero rows.

For example, removing a codelist leaves the concept cohort’s reference
unresolved:

``` r

draft <- removeCodelist(sap, "diabetes")
problems <- checkSap(draft, validation = "silent")
problems |>
  select("message")
#> # A tibble: 1 × 1
#>   message                                           
#>   <chr>                                             
#> 1 Cohort cases has an undefined codelist (diabetes).
```

The `validation` argument controls reference checks wherever it is
available:

| Value | Behaviour |
|----|----|
| `"none"` | Skip reference checks. |
| `"silent"` | Check without reporting; [`checkSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/checkSap.md) returns the problems. |
| `"message"` | Check and report the result as messages. |
| `"warning"` | Check and warn if references are missing. |
| `"error"` | Check and stop if references are missing. |

[`createSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/createSap.md),
[`newSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/newSap.md),
[`importSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/importSap.md),
and
[`checkSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/checkSap.md)
default to `"message"`. Editing functions and
[`exportSap()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/exportSap.md)
default to `"none"`, so a draft can be edited in several steps. Field
and value validation remains active with every option. A successful
reference check does not evaluate whether the study design is
scientifically appropriate.

## Save and read the SAP

Export the complete plan after checking references:

``` r

path <- tempfile("OmopSap-")
file <- exportSap(sap, path = path, validation = "error")
#> ✔ No problems detected in SAP.
#> ! Directory does not exist, attempting to create.
basename(file)
#> [1] "sap_SAP-EXAMPLE_1-0-0.json"
```

The directory is created if needed. The filename uses the study
identifier and study version. Exporting the same identifier and version
to the same directory replaces the existing file; use a new study
version or directory to keep a separate revision.

Import restores the component classes and typed values:

``` r

importedSap <- importSap(file)
#> ✔ No problems detected in SAP.
identical(importedSap, sap)
#> [1] TRUE
```

The JSON includes `sap_schema_version` and `generated_at`. The schema
version identifies the format; the study version labels your protocol
revision.

``` r

sapSchemaVersion(sap)
#> [1] "0.1.0"
supportedSapSchemaVersions()
#> [1] "0.1.0"
```

[`changeSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/OmopSap/reference/changeSapSchemaVersion.md)
currently accepts the existing version only; migrations between
different schema versions are not implemented. Preserve the version
stored in an exported file when sharing it.

For full argument tables and more examples, follow the component guides
linked above. To extend the supported types, see [Extending
OmopSap](https://oxford-pharmacoepi.github.io/OmopSap/articles/developing-omopsap.md).
