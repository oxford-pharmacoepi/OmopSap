
#' Current SAP schema version
#'
#' This is the latest supported and recommended SAP schema version.
#'
#' @returns A single character string identifying the latest supported SAP
#'   schema version.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' currentSapSchemaVersion()
#'
currentSapSchemaVersion <- function() {
  return(supportedSapSchemaVersions()[[1L]])
}

#' Supported SAP schema versions
#'
#' These are all the supported SAP schema versions, although the latest is
#' always recommended. See latest with `currentSapSchemaVersion()`. Use
#' `changeSapSchemaVersion()` to change the version of a `sap` object.
#'
#' @returns A character vector of supported SAP schema versions, ordered from
#'   newest to oldest.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' supportedSapSchemaVersions()
#'
supportedSapSchemaVersions <- function() {
  versions <- names(sapSchema)
  return(versions[order(numeric_version(versions), decreasing = TRUE)])
}

#' Change the SAP schema version
#'
#' @inheritParams sapDoc
#' @inheritParams sapSchemaVersionDoc
#'
#' @returns The original `omop_sap` object when its version already matches.
#'   Migrations between different schema versions are not yet implemented.
#' @export
#'
changeSapSchemaVersion <- function(sap,
                                   sapSchemaVersion = currentSapSchemaVersion(),
                                   validation = "none") {
  # input validation
  sap <- validateSapArgument(sap)
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  if (!identical(sapSchemaVersion, sap$sap_schema_version)) {
    cli::cli_abort("Migration between different SAP schema versions is not yet implemented.")
  }
  return(validateSap(sap, validation = validation))
}

#' Get the SAP schema version of a given `sap` object
#'
#' @inheritParams sapDoc
#'
#' @returns The schema version of `sap`, as a single character string.
#' @export
#'
sapSchemaVersion <- function(sap) {
  # input validation
  sap <- validateSapArgument(sap)

  return(sap$sap_schema_version)
}

schemaTypes <- function(object, version = currentSapSchemaVersion()) {
  version <- validateSapSchemaVersion(version)
  omopgenerics::assertCharacter(object, length = 1)
  if (identical(object, "data_source_modification")) {
    return(names(dataSourceModificationDefinitions))
  }
  if (identical(object, "analysis")) {
    return(names(analysisDefinitions))
  }
  if (identical(object, "cohort")) {
    return(names(baseCohortDefinitions))
  }
  if (identical(object, "cohort_inclusion")) {
    return(names(cohortInclusionDefinitions))
  }
  if (is.null(sapTypes[[version]])) {
    cli::cli_abort("No type definitions for SAP schema version {.val {version}}.")
  }
  types <- sapTypes[[version]] |>
    dplyr::filter(.data$object == .env$object) |>
    dplyr::pull("type_id")

  return(types)
}

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0L ||
      (is.atomic(x) && length(x) == 1L && is.na(x))) {
    return(y)
  }
  return(x)
}

componentDefinition <- function(definition,
                                field,
                                argument = "json_argument",
                                call = parent.frame()) {
  if ("sections" %in% names(definition)) {
    fields <- purrr::imap(definition$sections, \(section, sectionName) {
      purrr::map(section$fields, \(fieldDefinition) {
        fieldDefinition$section <- sectionName
        fieldDefinition
      })
    }) |>
      unlist(recursive = FALSE, use.names = FALSE)
  } else {
    fields <- definition$fields
  }
  matches <- fields |>
    purrr::keep(\(candidate) identical(candidate[[argument]], field))
  if (length(matches) == 0L) {
    cli::cli_abort(
      "Field {.arg {field}} does not exist in {.cls {definition$object}}.", call = call
    )
  }
  if (length(matches) > 1L) {
    cli::cli_abort(
      "Field {.arg {field}} is defined more than once in {.cls {definition$object}}.",
      call = call
    )
  }
  return(matches[[1]])
}

componentFields <- function(component, typeId) {
  types <- switch(
    component,
    analysis = names(analysisDefinitions),
    data_source_modification = names(dataSourceModificationDefinitions),
    base_cohort = names(baseCohortDefinitions),
    cohort_inclusion = names(cohortInclusionDefinitions),
    cli::cli_abort("Unknown YAML component {.val {component}}.")
  )
  omopgenerics::assertChoice(typeId, types, length = 1, nm = "typeId")
  switch(
    component,
    base_cohort = c(baseCohortDefinition$common_fields, baseCohortDefinitions[[typeId]]$fields),
    cohort_inclusion = c(
      cohortInclusionDefinition$common_fields,
      cohortInclusionDefinitions[[typeId]]$fields
    ),
    analysis = c(analysisDefinition$common_fields, analysisDefinitions[[typeId]]$fields),
    data_source_modification = c(
      dataSourceModificationDefinition$common_fields,
      dataSourceModificationDefinitions[[typeId]]$fields
    )
  )
}
