
#' Construct study metadata from a list
#'
#' @param x A named list containing `study_id`, `title`, `authors`, `version`,
#'   and `description`. All five fields must be present and cannot contain
#'   `NULL` or `NA`. `study_id` and `version` must be single strings; `authors`
#'   may be an empty character vector. Character vectors supplied for `title`
#'   or `description` are collapsed with newlines, as in [createSapStudy()].
#' @inheritParams sapSchemaVersionDoc
#'
#' @return An object of class `omop_sap_study`.
#' @export
#'
newSapStudy <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  # input validation
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  fields <- studyDefinition$fields
  fieldNames <- purrr::map_chr(fields, "json_argument")
  omopgenerics::assertList(x, na = TRUE)
  if (length(x) > 0 && (is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))))) {
    cli::cli_abort("{.arg x} must be a named list with non-empty names.")
  }
  present <- names(x)
  duplicates <- unique(present[duplicated(present)])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated fields in {.cls omop_sap_study}: {duplicates}.")
  }
  required <- purrr::map_lgl(fields, "required")
  missing <- setdiff(fieldNames[required], present)
  if (length(missing) > 0) {
    cli::cli_abort("Missing compulsory fields in {.cls omop_sap_study}: {missing}.")
  }
  unexpected <- setdiff(present, fieldNames)
  if (length(unexpected) > 0) {
    cli::cli_inform(c("!" = "Extra fields ignored in {.cls omop_sap_study}: {unexpected}."))
  }
  x <- purrr::map(fields, \(field) {
    validateStudyField(x[[field$json_argument]], field$json_argument)
  }) |>
    rlang::set_names(fieldNames)

  # add the class
  x <- structure(x, class = c("omop_sap_study", "list"))

  return(x)
}

validateStudyField <- function(x, field, call = parent.frame()) {
  definition <- purrr::keep(studyDefinition$fields, \(candidate) {
    identical(candidate$json_argument, field)
  })
  if (length(definition) != 1L) {
    cli::cli_abort("Field {.arg {field}} does not exist in {.cls omop_sap_study}.", call = call)
  }
  definition <- definition[[1]]
  validateField(
    x = x,
    field = field,
    required = definition$required,
    input = definition$input,
    call = call
  )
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
#' library(OmopSap)
#'
#' study <- createSapStudy("EUPAS00000000000")
#' study
#'
#' study <- createSapStudy(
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
createSapStudy <- function(studyId,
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
    newSapStudy()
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
  value <- validateStudyField(value, i)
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
#' @param field One of the study fields (`study_id`, `title`, `authors`, `version`,
#'   and `description`).
#' @param value The value to assign, validated using the same rules as
#'   [newSapStudy()]. Character vectors for `title` and `description` are
#'   collapsed with newlines. Reset these fields with `""`, or clear authors
#'   with `character()`. Values cannot contain `NULL` or `NA`.
#' @inheritParams sapDoc
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' # create study metadata
#' study <- createSapStudy(studyId = "EUPAS00000000")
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
    newSapStudy(sapSchemaVersion = version) |>
    unclass()
  study[field] <- list(validateStudyField(value, field))
  sap$study <- study

  sap <- validateSap(sap, validation = validation)
  return(sap)
}
