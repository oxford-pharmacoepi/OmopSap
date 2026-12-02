
#' Construct study metadata from a list
#'
#' @param x A named list containing `study_id`, `title`, `authors`, `version`,
#'   and `description`. All five fields must be present and cannot contain
#'   `NULL` or `NA`. `study_id` and `version` must be single strings; `authors`
#'   may be an empty character vector. Character vectors supplied for `title`
#'   or `description` are collapsed with newlines, as in [createStudySap()].
#' @inheritParams sapSchemaVersionDoc
#'
#' @return An object of class `omop_sap_study`.
#' @export
#'
newStudySap <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  # input validation
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  x <- validateInput(x, "omop_sap_study", version = sapSchemaVersion)
  x <- x |>
    purrr::imap(\(value, field) {
      validateObject(value, "omop_sap_study", field, version = sapSchemaVersion)
    })

  # add the class
  x <- structure(x, class = c("omop_sap_study", "list"))

  return(x)
}

#' Create the study metadata component of a SAP
#'
#' @param studyId Immutable study identifier, supplied as a single string.
#' @param title Study title. Character vectors are collapsed with newlines.
#'   Defaults to `""` when no title is supplied.
#' @param authors Character vector of study authors. Defaults to an empty
#'   character vector.
#' @param version Study version label, supplied as a single string containing
#'   only numbers, `.` or `-`.
#' @param description Study description. Character vectors are collapsed with
#'   newlines. Defaults to `""` when no description is supplied.
#'
#' @details
#' Arguments cannot contain `NULL` or `NA`. To reset the title or description,
#' use `""`; to clear the authors, use `character()`. Empty fields are displayed
#' as a dash when printed.
#'
#' @return An object of class `omop_sap_study`.
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' study <- createStudySap("EUPAS00000000000")
#' study
#'
#' study <- createStudySap(
#'   studyId = "EUPAS00000000000",
#'   title = "Effectiveness of drug A",
#'   authors = c("Martí Català", "Shihao Shenzhang", "Niko Moller-Grell"),
#'   version = "1.2.10",
#'   description = "This study assesses the effectiveness of drug A in the UK."
#' )
#' study
#'
#' print(study, description = FALSE)
#'
createStudySap <- function(studyId,
                           title = "",
                           authors = character(),
                           version = "1.0.0",
                           description = "") {
  list(
    study_id = studyId,
    title = title,
    authors = authors,
    version = version,
    description = description
  ) |>
    newStudySap()
}

#' @export
print.omop_sap_study <- function(x, description = TRUE, ...) {
  # format metadata for display
  metadata <- x |>
    purrr::imap(\(value, field) {
      if (field == "authors") {
        value <- paste0(value, collapse = " & ")
      }
      if (!nzchar(value)) {
        value <- "\u2500"
      }
      if (field == "version") {
        value <- paste0("\u2018", as.character(value), "\u2019")
      }
      return(value)
    })

  # print metadata
  cli_title("OMOP Study metadata")
  cli::cli_inform(c(
    "*" = "{.emph Study ID}: {.strong {metadata$study_id}}",
    "*" = "{.emph Title}: {metadata$title}",
    "*" = "{.emph Authors}: {metadata$authors}",
    "*" = "{.emph Version}: {metadata$version}",
    if (description) c("*" = "{.emph Description}: {metadata$description}")
  ))
  invisible(x)
}
cli_title <- function(title) {
  width <- max(0, cli::console_width() - nchar(title) - 7)
  rule <- strrep("\u2500", width)
  cli::cli_inform("\u2500\u2500 {.pkg {title}} \u2500\u2500{rule}")
}

#' @export
`[[<-.omop_sap_study` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1)
  value <- validateObject(value, "omop_sap_study", i)
  NextMethod()
}

#' @export
`$<-.omop_sap_study` <- function(x, i, value) {
  x[[i]] <- value
  return(x)
}

#' @export
`[<-.omop_sap_study` <- function(x, i, value) {
  cli::cli_abort(c(x = "Use `$` or `[[` to edit individual study fields."))
}

#' Update the study metadata of a SAP
#'
#' @param sap A `omop_sap` object.
#' @param field One of the study fields (`study_id`, `title`, `authors`, `version`,
#' and `description`).
#' @param value The value to assign, validated using the same rules as
#'   [newStudySap()]. Character vectors for `title` and `description` are
#'   collapsed with newlines. Reset these fields with `""`, or clear authors
#'   with `character()`. Values cannot contain `NULL` or `NA`.
#' @inheritParams validateSap
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' # create study metadata
#' study <- createStudySap(studyId = "EUPAS00000000")
#' study
#'
#' # nearly empty SAP
#' sap <- createSap(study = study)
#' sap
#'
#' # update the title
#' sap <- sap |>
#'   updateStudy("title", "Effectiveness of drug B")
#' sap
#'
updateStudy <- function(sap, field, value, validation = "none") {
  # input validation
  validateSapArgument(sap)
  version <- sap$sap_schema_version %||% currentSapSchemaVersion()

  # update study metadata
  study <- sap$study |>
    newStudySap(sapSchemaVersion = version) |>
    unclass()
  study[field] <- list(validateObject(value, "omop_sap_study", field, version = version))
  sap$study <- study

  sap <- validateSap(sap, validation = validation)
  return(sap)
}
