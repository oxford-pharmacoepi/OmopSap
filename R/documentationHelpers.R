
#' Helper for consistent documentation of `sap`.
#'
#' @param sap An `omop_sap` object.
#'
#' @name sapDoc
#' @keywords internal
NULL

parameterDocumentation <- function(component) {
  version <- currentSapSchemaVersion()
  fields <- typeParameterInfo(component, version)

  sections <- purrr::map_chr(schemaTypes(component, version = version), \(type) {
    parameters <- fields |>
      dplyr::filter(.data$type_id %in% !!type)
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

#' Helper for consistent documentation of `sapSchemaVersion`.
#'
#' @param sapSchemaVersion A valid SAP schema version, it must be a choice of
#' `supportedSapSchemaVersions()`. Current recommended version:
#' "`r currentSapSchemaVersion()`".
#'
#' @name sapSchemaVersionDoc
#' @keywords internal
NULL
