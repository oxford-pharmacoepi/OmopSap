
#' Current SAP schema version
#'
#' This is the latest supported and recommended SAP schema version.
#'
#' @returns A single character string identifying the latest supported SAP
#'   schema version.
#' @export
#'
#' @examples
#' library(shinySAP)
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
#' library(shinySAP)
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
