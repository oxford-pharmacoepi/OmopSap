
#' Shared SAP arguments
#'
#' @param sap An `omop_sap` object.
#' @param validation Reference checking and reporting: `"none"` skips reference
#'   checks, `"silent"` checks without output, `"message"` displays the results,
#'   `"warning"` warns about problems, and `"error"` stops if problems are found.
#'   Constructors and editing functions always validate individual fields and
#'   values, regardless of this option.
#'
#' @name sapDoc
#' @keywords internal
NULL

#' Shared SAP component arguments
#'
#' @param dataSources An `omop_sap_data_source` collection created with
#'   [createSapDataSource()] or [newSapDataSource()]. It may be empty or contain
#'   multiple data sources, identified by unique acronyms.
#' @param dataSourceModifications An ordered `omop_sap_data_source_modification`
#'   collection created with [createSapDataSourceModification()] or
#'   [newSapDataSourceModification()]. It may be empty or contain multiple
#'   steps. Their supplied order is preserved.
#' @param cohorts A named `omop_sap_cohort` collection created with
#'   [createSapCohort()] or [newSapCohort()]. Names must be unique within the
#'   collection. Each cohort contains one base cohort and ordered inclusion
#'   criteria.
#' @param analyses A named `omop_sap_analysis` collection created with
#'   [createSapAnalysis()] or [newSapAnalysis()]. Names must be unique within
#'   the collection.
#' @param inclusions An ordered `omop_sap_cohort_inclusion` collection created
#'   with [createSapCohortInclusion()] or [newSapCohortInclusion()]. It may be
#'   empty or contain multiple criteria. Their supplied order is preserved.
#'
#' @name sapComponentsDoc
#' @keywords internal
NULL

#' Shared SAP schema version argument
#'
#' @param sapSchemaVersion SAP schema version, supplied as a single string from
#'   [supportedSapSchemaVersions()]. The default is [currentSapSchemaVersion()].
#'
#' @name sapSchemaVersionDoc
#' @keywords internal
NULL

#' Shared cohort name argument
#'
#' @param cohortName A cohort name, supplied as a single non-empty string.
#'   [removeCohort()] also accepts a character vector of names. Names identify
#'   entries in `sap$cohorts` and must be unique within a SAP.
#'
#' @name cohortNameDoc
#' @keywords internal
NULL

#' Shared data source selection argument
#'
#' @param dataSourceName A character vector of unique, non-empty data source
#'   acronyms. Defaults to `character()`, which selects all data sources.
#'
#' @name dataSourceSelectionDoc
#' @keywords internal
NULL

parameterDocumentation <- function(component) {
  version <- currentSapSchemaVersion()
  fields <- typeParameterInfo(component, version)

  sections <- purrr::map_chr(schemaTypes(component, version = version), \(type) {
    parameters <- fields |>
      dplyr::filter(.data$type_id %in% .env$type)
    heading <- paste0("### `", type, "`\n\n")
    if (nrow(parameters) == 0) {
      return(paste0(heading, "No additional parameters."))
    }

    defaults <- dplyr::if_else(is.na(parameters$default), "Required", paste0("`", parameters$default, "`"))
    rows <- paste0(
      "| `", parameters$argument, "` | `", parameters$type, "` | ", defaults, " | ", parameters$description, " |"
    )
    table <- paste(c(
      "| Parameter | Type | Default | Description |",
      "| --- | --- | --- | --- |",
      rows
    ), collapse = "\n")

    return(paste0(heading, table))
  })

  return(paste(sections, collapse = "\n\n"))
}
