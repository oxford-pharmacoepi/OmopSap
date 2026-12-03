
validationOptions <- c("none", "silent", "message", "warning", "error")

#' Check consistency between SAP components
#'
#' Check that referenced data sources, cohorts, and codelists are defined in the
#' SAP, and report unused components. Component constructors validate individual
#' inputs; this function checks the assembled plan.
#'
#' @inheritParams sapDoc
#'
#' @details
#' References are identified by their input types in the component CSV files.
#' Data source acronyms are checked in modifications and analyses. Cohort and
#' codelist names are checked in cohort base parameters, inclusion criteria,
#' and analyses wherever their input types declare a reference. Empty data
#' source selections mean all data sources; optional `NULL` references are
#' skipped.
#'
#' A cohort is used if an analysis references it, directly or through another
#' cohort's dependencies. Data sources must be selected by an analysis; selecting
#' one only in a modification does not count as use. An analysis with an empty
#' source selection uses all defined sources. A codelist is used when another
#' component references it, even if the referencing cohort is not analysed.
#' Unused components follow the same reporting options as missing references,
#' including stopping when `validation = "error"`.
#'
#' @return Invisibly, a tibble with `path` and `message`, containing one row for
#'   each missing reference or unused component. A SAP without these problems
#'   returns zero rows with the same columns. With `validation = "none"`, checks
#'   are skipped and an empty tibble is returned.
#' @export
#'
#' @examples
#' library(OmopSap)
#' library(omopgenerics)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS00000000"),
#'   cohorts = c(
#'     createSapCohort("population", "denominator"),
#'     createSapCohort("cases", "concept", conceptSet = "diabetes")
#'   ),
#'   analyses = createSapAnalysis(
#'     "incidence", "incidence", denominatorCohortName = "population",
#'     outcomeCohortName = "cases"
#'   ),
#'   validation = "none"
#' )
#' checkSap(sap)
#'
#' sap <- appendCodelist(sap, newCodelist(list(diabetes = 201826L)))
#' checkSap(sap)
#'
checkSap <- function(sap,
                     validation = "message") {
  # input check
  sap <- validateSapArgument(sap)
  omopgenerics::assertChoice(validation, validationOptions, length = 1)

  if (validation == "none") {
    problems <- dplyr::tibble(path = character(), message = character())
    return(invisible(problems))
  }

  # find problems
  problems <- sapProblems(sap)

  # report problems
  reportProblems(problems, validation)

  invisible(problems)
}

# Check references and return the SAP for constructors and editing functions.
validateSap <- function(sap, validation = "message") {
  checkSap(sap, validation = validation)
  return(sap)
}

sapProblems <- function(sap) {
  # collect references and defined names
  references <- sapReferences(sap)
  labels <- c(codelists = "Codelist", data_sources = "Data source", cohorts = "Cohort")
  defined <- purrr::imap(labels, \(label, target) {
    dplyr::tibble(target = target, reference = as.character(names(sap[[target]])), label = label)
  }) |>
    dplyr::bind_rows()

  # referenced components that are not defined
  missing <- references |>
    dplyr::anti_join(defined, by = c("target", "reference")) |>
    dplyr::transmute(
      path = .data$path,
      message = paste0(
        .data$context, " has an undefined ", tolower(.env$labels[.data$target]),
        " (", .data$reference, ")", .data$detail, "."
      )
    )

  # defined components that do not contribute to the plan
  unused <- defined |>
    dplyr::anti_join(usedSapComponents(references), by = c("target", "reference")) |>
    dplyr::transmute(
      path = paste0(.data$target, "[[", encodeString(.data$reference, quote = '"'), "]]"),
      message = paste0(.data$label, " ", .data$reference, " is not used.")
    )

  return(dplyr::bind_rows(missing, unused))
}

sapReferences <- function(sap) {
  # modifications retain their ordered positions
  modifications <- purrr::imap(sap$data_source_modifications, \(modification, index) {
    sapComponentReferences(
      modification,
      "data_source_modification",
      modification$data_source_modification_type,
      sap,
      paste0("data_source_modifications[[", index, "]]"),
      paste("Data source modification", index)
    )
  })

  # cohorts contain a base definition and ordered inclusion criteria
  cohorts <- purrr::imap(sap$cohorts, \(cohort, name) {
    path <- paste0("cohorts[[", encodeString(name, quote = '"'), "]]")
    base <- sapComponentReferences(
      cohort$base_cohort,
      "base_cohort",
      cohort$base_cohort$cohort_type,
      sap,
      paste0(path, "$base_cohort"),
      paste("Cohort", name),
      cohort = name
    )
    inclusions <- purrr::imap(cohort$inclusions, \(inclusion, index) {
      sapComponentReferences(
        inclusion,
        "cohort_inclusion",
        inclusion$inclusion_type,
        sap,
        paste0(path, "$inclusions[[", index, "]]"),
        paste("Inclusion", index, "of cohort", name),
        cohort = name
      )
    })
    return(dplyr::bind_rows(base, inclusions))
  })

  # analyses are identified by their names
  analyses <- purrr::imap(sap$analyses, \(analysis, name) {
    sapComponentReferences(
      analysis,
      "analysis",
      analysis$analysis_type,
      sap,
      paste0("analyses[[", encodeString(name, quote = '"'), "]]"),
      paste("Analysis", name)
    )
  })

  return(dplyr::bind_rows(
    dplyr::tibble(
      target = character(), reference = character(), path = character(),
      context = character(), detail = character(), component = character(), cohort = character()
    ),
    modifications, unname(cohorts), unname(analyses)
  ))
}

sapComponentReferences <- function(x, component, typeId, sap, path, context, cohort = NA_character_) {
  targets <- c(
    source_names = "data_sources",
    cohort_name = "cohorts",
    cohort_names = "cohorts",
    codelist_name = "codelists"
  )
  fields <- componentValidationSchema(component, version = sap$sap_schema_version, typeId = typeId) |>
    dplyr::as_tibble() |>
    dplyr::filter(.data$type %in% names(.env$targets))

  references <- purrr::map2(fields$argument, fields$type, \(argument, type) {
    target <- targets[[type]]
    reference <- x[[argument]]
    if (type == "source_names" && length(reference) == 0) {
      reference <- names(sap$data_sources)
    }
    detail <- if (component == "analysis") {
      paste0(" in ", gsub("_([a-z])", "\\U\\1", argument, perl = TRUE))
    } else {
      ""
    }

    dplyr::tibble(
      target = target, reference = as.character(reference), path = paste0(path, "$", argument),
      context = context, detail = detail, component = component, cohort = cohort
    )
  })

  return(dplyr::bind_rows(references))
}

usedSapComponents <- function(references) {
  # analyses determine which data sources and cohorts contribute
  analyses <- references |>
    dplyr::filter(.data$component == "analysis")
  cohorts <- analyses |>
    dplyr::filter(.data$target == "cohorts") |>
    dplyr::pull("reference")

  # follow cohort dependencies until no more cohorts are added
  repeat {
    dependencies <- references |>
      dplyr::filter(.data$target == "cohorts", .data$cohort %in% .env$cohorts) |>
      dplyr::pull("reference")
    updated <- union(cohorts, dependencies)
    if (setequal(updated, cohorts)) break
    cohorts <- updated
  }

  # codelists can be used by cohorts that are not yet analysed
  codelists <- references |>
    dplyr::filter(.data$target == "codelists")

  return(dplyr::bind_rows(
    dplyr::select(analyses, "target", "reference"),
    dplyr::select(codelists, "target", "reference"),
    dplyr::tibble(target = "cohorts", reference = cohorts)
  ))
}

reportProblems <- function(problems, validation) {
  if (validation == "silent") {
    return(problems)
  }
  if (nrow(problems) == 0) {
    cli::cli_inform(c("v" = "No problems detected in SAP."))
    return(problems)
  }

  # Component names are text, including any braces used in those names.
  details <- gsub("([{}])", "\\1\\1", problems$message)
  message <- c("{nrow(problems)} problem{?s} found:", details)
  symbol <- switch(validation,
    "message" = "i",
    "warning" = "!",
    "error" = "x"
  )
  names(message) <- c(symbol, rep("*", nrow(problems)))
  if (validation == "message") {
    cli::cli_inform(message = message)
  } else if (validation == "warning") {
    cli::cli_warn(message = message)
  } else if (validation == "error") {
    cli::cli_abort(message = message)
  }
  return(problems)
}
