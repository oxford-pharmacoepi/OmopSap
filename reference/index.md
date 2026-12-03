# Package index

## Create, check, and share a SAP

- [`createSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSap.md)
  : Create a complete SAP from its components
- [`newSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSap.md)
  : Create a structured Statistical Analysis Plan
- [`checkSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/checkSap.md)
  : Check references between SAP components
- [`sapTypeInfo()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapTypeInfo.md)
  : Discover SAP types and their arguments
- [`exportSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/exportSap.md)
  : Export a SAP to a JSON file
- [`importSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/importSap.md)
  : Import a SAP from a JSON file

## Study metadata

- [`createSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapStudy.md)
  : Create the study metadata component of a SAP
- [`newSapStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapStudy.md)
  : Construct study metadata from a list
- [`updateStudy()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateStudy.md)
  : Update the study metadata of a SAP

## Data sources

- [`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
  : Create a SAP data source from descriptive fields
- [`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md)
  : Create a Data Source Description
- [`updateDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSource.md)
  : Update a field in a SAP data source
- [`appendDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSource.md)
  : Append data sources to a SAP
- [`removeDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSource.md)
  : Remove data sources from a SAP

## Data source modifications

- [`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
  : Create a SAP data source modification
- [`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md)
  : Construct an ordered collection of data source modifications
- [`updateDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateDataSourceModification.md)
  : Update a SAP data source modification by position
- [`appendDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendDataSourceModification.md)
  : Append data source modifications to a SAP
- [`removeDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeDataSourceModification.md)
  : Remove data source modifications from a SAP by position

## Codelists

- [`appendCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCodelist.md)
  : Append codelists to a SAP
- [`updateCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCodelist.md)
  : Update codelists in a SAP
- [`removeCodelist()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCodelist.md)
  : Remove codelists from a SAP

## Cohorts and inclusion criteria

- [`newSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  [`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  [`updateCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  [`appendCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  [`removeCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  : Create and edit SAP cohorts
- [`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
  : Create a cohort inclusion criterion
- [`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md)
  : Construct an ordered collection of cohort inclusion criteria
- [`updateCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/updateCohortInclusion.md)
  : Update a cohort inclusion criterion by position
- [`appendCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/appendCohortInclusion.md)
  : Append inclusion criteria to a cohort
- [`removeCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/removeCohortInclusion.md)
  : Remove cohort inclusion criteria by position

## Analyses

- [`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  [`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  [`updateAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  [`appendAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  [`removeAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  : Create and edit SAP analyses

## Schema versions

- [`currentSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/currentSapSchemaVersion.md)
  : Current SAP schema version

- [`supportedSapSchemaVersions()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/supportedSapSchemaVersions.md)
  : Supported SAP schema versions

- [`sapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapSchemaVersion.md)
  :

  Get the SAP schema version of a given `sap` object

- [`changeSapSchemaVersion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/changeSapSchemaVersion.md)
  : Change the SAP schema version

## Shiny application

- [`runSapApp()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/runSapApp.md)
  : Launch the SAP authoring app
