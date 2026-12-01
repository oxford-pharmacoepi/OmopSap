
validationOptions <- c("silent", "message", "warning", "error")

#' Check references between SAP components
#'
#' Check that referenced data sources, cohorts, and codelists are defined in the
#' SAP. Component constructors validate individual inputs; this function checks
#' the references between those components after they have been assembled.
#'
#' @param sap An `omop_sap` object.
#' @param validation How to report problems: `"silent"` returns them without
#'   output, `"message"` displays them, `"warning"` warns, and `"error"` stops if
#'   any problems are found.
#'
#' @details
#' References are identified by their input types in the component CSV files.
#' Data source acronyms are checked in modifications and analyses. Cohort and
#' codelist names are checked in cohort base parameters, inclusion criteria,
#' and analyses wherever their input types declare a reference. Empty data
#' source selections mean all data sources; optional `NULL` references are
#' skipped.
#'
#' @return Invisibly, a tibble with `path` and `message`, containing one row for
#'   each missing reference. A SAP without missing references returns zero rows
#'   with the same columns.
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' sap <- createSap(
#'   study = createStudySap("EUPAS00000000"),
#'   cohorts = createSapCohort("cases", "concept", conceptSet = "diabetes"),
#'   validate = FALSE
#' )
#' checkSap(sap)
#'
#' sap <- appendCodelist(sap, omopgenerics::newCodelist(list(diabetes = 201826L)))
#' checkSap(sap)
#'
checkSap <- function(sap,
                     validation = "message") {
  # input check
  sap <- validateSapArgument(sap)
  omopgenerics::assertChoice(validation, validationOptions, length = 1)

  # find problems
  problems <- sapProblems(sap)

  # report problems
  reportProblems(problems, validation)

  invisible(problems)
}

sapProblems <- function(sap) {
  # modifications retain their ordered positions
  modifications <- purrr::imap(sap$data_source_modifications, function(modification, index) {
    sapReferenceProblems(
      modification, "data_source_modification",
      modification$data_source_modification_type, sap,
      paste0("data_source_modifications[[", index, "]]")
    )
  })

  # cohorts contain a base definition and ordered inclusion criteria
  cohorts <- purrr::imap(sap$cohorts, function(cohort, name) {
    path <- paste0("cohorts[[", encodeString(name, quote = '"'), "]]")
    base <- sapReferenceProblems(
      cohort$base_cohort, "base_cohort", cohort$base_cohort$cohort_type, sap,
      paste0(path, "$base_cohort")
    )
    inclusions <- purrr::imap(cohort$inclusions, function(inclusion, index) {
      sapReferenceProblems(
        inclusion, "cohort_inclusion", inclusion$inclusion_type, sap,
        paste0(path, "$inclusions[[", index, "]]")
      )
    })
    return(dplyr::bind_rows(base, inclusions))
  })

  # analyses are identified by their names
  analyses <- purrr::imap(sap$analyses, function(analysis, name) {
    sapReferenceProblems(
      analysis, "analysis", analysis$analysis_type, sap,
      paste0("analyses[[", encodeString(name, quote = '"'), "]]")
    )
  })

  return(dplyr::bind_rows(
    dplyr::tibble(path = character(), message = character()),
    modifications, unname(cohorts), unname(analyses)
  ))
}

sapReferenceProblems <- function(x, component, typeId, sap, path) {
  targets <- c(
    source_names = "data_sources", cohort_name = "cohorts",
    cohort_names = "cohorts", codelist_name = "codelists"
  )
  fields <- componentValidationSchema(component, version = sap$sap_schema_version, typeId = typeId) |>
    dplyr::as_tibble() |>
    dplyr::filter(.data$type %in% names(targets))

  problems <- purrr::map2(fields$argument, fields$type, function(argument, type) {
    target <- targets[[type]]
    label <- switch(target, data_sources = "data source", cohorts = "cohort", codelists = "codelist")
    fieldPath <- paste0(path, "$", argument)

    return(dplyr::tibble(reference = setdiff(as.character(x[[argument]]), names(sap[[target]]))) |>
      dplyr::transmute(
        path = fieldPath,
        message = paste0(fieldPath, ": undefined ", label, " ", encodeString(.data$reference, quote = '"'), ".")
      ))
  })

  return(dplyr::bind_rows(problems))
}

reportProblems <- function(problems, validation) {
  if (validation != "silent") {
    if (nrow(problems) == 0) {
      cli::cli_inform(c("v" = "No problems detected in SAP."))
    } else {
      # Reference names are text, including any braces used in those names.
      details <- gsub("([{}])", "\\1\\1", problems$message)
      message <- c("{nrow(problems)} problem{?s} found:", details)
      symb <- switch(validation,
        "message" = "i",
        "warning" = "!",
        "error" = "x"
      )
      names(message) <- c(symb, rep("*", nrow(problems)))
      if (validation == "message") {
        cli::cli_inform(message = message)
      } else if (validation == "warning") {
        cli::cli_warn(message = message)
      } else if (validation == "error") {
        cli::cli_abort(message = message)
      }
    }
  }
  return(problems)
}
