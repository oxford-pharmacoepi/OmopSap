# Shared SAP component arguments

Shared SAP component arguments

## Arguments

- dataSources:

  An `omop_sap_data_source` collection created with
  [`createSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSource.md)
  or
  [`newSapDataSource()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSource.md).
  It may be empty or contain multiple data sources, identified by unique
  acronyms.

- dataSourceModifications:

  An ordered `omop_sap_data_source_modification` collection created with
  [`createSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapDataSourceModification.md)
  or
  [`newSapDataSourceModification()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapDataSourceModification.md).
  It may be empty or contain multiple steps. Their supplied order is
  preserved.

- cohorts:

  A named `omop_sap_cohort` collection created with
  [`createSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md)
  or
  [`newSapCohort()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapCohorts.md).
  Names must be unique within the collection. Each cohort contains one
  base cohort and ordered inclusion criteria.

- analyses:

  A named `omop_sap_analysis` collection created with
  [`createSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md)
  or
  [`newSapAnalysis()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/sapAnalyses.md).
  Names must be unique within the collection.

- inclusions:

  An ordered `omop_sap_cohort_inclusion` collection created with
  [`createSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/createSapCohortInclusion.md)
  or
  [`newSapCohortInclusion()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/newSapCohortInclusion.md).
  It may be empty or contain multiple criteria. Their supplied order is
  preserved.
