#' Create and edit SAP cohorts
#'
#' @description
#' Create named cohorts from a base cohort type and optional ordered inclusion
#' criteria, or edit the cohorts stored in a SAP. The base type determines which
#' additional arguments are accepted by [createSapCohort()] and [updateCohort()].
#'
#' Use `sapTypeInfo("cohort")` to list available types and
#' `sapTypeInfo("cohort", "concept")` to see a type's arguments, accepted inputs,
#' and defaults. The same information is listed below. Arguments without a
#' default are required; omitted arguments with defaults use those values.
#'
#' @param x A named list of cohorts or an `omop_sap_cohort` collection. Each
#'   cohort contains `base_cohort` and `inclusions`. The collection names are
#'   the cohort names and must be unique. Missing inclusions default to an
#'   empty list.
#' @param cohortType Base cohort type, it can be either of:
#' `r paste0("\"", schemaTypes("cohort"), "\"", collapse = ", ")`.
#' @param ... Named base cohort parameters in camel case or snake case.
#'   Omitted parameters use the defaults shown below.
#'   Updates retain unspecified parameters. Changing `cohortType` discards the
#'   previous base parameters; supply all parameters required by the new type.
#'   Updates can also replace `inclusions`.
#' @inheritParams sapSchemaVersionDoc
#' @inheritParams sapDoc
#' @inheritParams cohortNameDoc
#' @inheritParams sapComponentsDoc
#'
#' @details
#' Base parameters and their defaults are defined in `inst/base_cohorts/`, with
#' shared type information in `inst/base_cohort.yaml`.
#' Parameters marked as required must be supplied. Stored parameter names use
#' snake case.
#'
#' Cohorts are sorted by name. Append rejects duplicate names; update edits an
#' existing cohort. Removal reports unknown names and skips them. Inclusion
#' order is preserved.
#'
#' [createSapCohort()] and the `inclusions` argument supplied to
#' [updateCohort()] also accept raw inclusion lists handled by
#' [newSapCohortInclusion()].
#'
#' `r parameterDocumentation("cohort")`
#'
#' @return Constructors return an `omop_sap_cohort` collection. Update, append,
#'   and remove return the updated `omop_sap` object.
#' @name sapCohorts
#'
#' @examples
#' library(OmopSap)
#'
#' # create a denominator using the default parameters
#' createSapCohort("all_people", "denominator")
#'
#' population <- createSapCohort(
#'   cohortName = "population",
#'   cohortType = "denominator",
#'   cohortDateRange = as.Date(c("2020-01-01", "2025-12-31")),
#'   ageGroup = list(c(18, 64), c(65, Inf)),
#'   daysPriorObservation = 365
#' )
#' population
#'
#' sap <- createSap(createSapStudy("EUPAS00000000"), cohorts = population)
#' sap <- sap |>
#'   appendCohort(createSapCohort("deaths", "death")) |>
#'   updateCohort("population", daysPriorObservation = 0) |>
#'   removeCohort("deaths")
#' sap$cohorts
#'
NULL

#' @rdname sapCohorts
#' @export
newSapCohort <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertList(x, na = TRUE)
  x <- unclass(x)
  if (length(x) == 0) {
    x <- list()
  }

  # cohort names identify entries, as with codelists
  if (length(x) > 0) {
    omopgenerics::assertCharacter(names(x), length = length(x), unique = TRUE, minNumCharacter = 1, nm = "cohortName")
  }

  # validate each cohort and keep a consistent name order
  cohorts <- x |>
    purrr::map(\(cohort) validateCohort(cohort, version = sapSchemaVersion))
  cohorts <- cohorts[sort(names(cohorts))]
  cohorts <- structure(cohorts, class = c("omop_sap_cohort", "list"))

  return(cohorts)
}

#' @rdname sapCohorts
#' @export
createSapCohort <- function(cohortName,
                            cohortType,
                            inclusions = list(),
                            ...) {
  omopgenerics::assertCharacter(cohortName, length = 1, minNumCharacter = 1)
  base <- c(list(cohort_type = cohortType), cohortArguments(list(...)))
  cohort <- list(base_cohort = base, inclusions = inclusions)
  cohorts <- list(cohort) |>
    rlang::set_names(cohortName)

  return(newSapCohort(cohorts))
}

#' @rdname sapCohorts
#' @export
updateCohort <- function(sap, cohortName, ..., validation = "none") {
  cohort <- cohortByName(sap, cohortName)
  changes <- cohortArguments(list(...))
  if (length(changes) == 0) {
    return(validateSap(sap, validation = validation))
  }

  # inclusions belong to the cohort, rather than its base parameters
  if ("inclusions" %in% names(changes)) {
    cohort$inclusions <- changes$inclusions
    changes$inclusions <- NULL
  }

  # keep existing parameters unless the base type changes
  if ("cohort_type" %in% names(changes) &&
      !identical(changes$cohort_type, cohort$base_cohort$cohort_type)) {
    cohort$base_cohort <- cohort$base_cohort["cohort_type"]
  }
  cohort$base_cohort[names(changes)] <- changes
  sap$cohorts[[cohortName]] <- cohort

  return(validateSap(sap, validation = validation))
}

#' @rdname sapCohorts
#' @export
appendCohort <- function(sap, cohorts, validation = "none") {
  validateSapArgument(sap)
  if (!inherits(cohorts, "omop_sap_cohort")) {
    cli::cli_abort(c(
      x = "{.arg cohorts} must be an {.cls omop_sap_cohort} collection.",
      i = "Use {.fun createSapCohort} to create a cohort."
    ))
  }
  if (length(cohorts) == 0) {
    return(validateSap(sap, validation = validation))
  }

  sap$cohorts <- c(unclass(sap$cohorts), unclass(cohorts))

  return(validateSap(sap, validation = validation))
}

#' @rdname sapCohorts
#' @export
removeCohort <- function(sap, cohortName, validation = "none") {
  validateSapArgument(sap)
  omopgenerics::assertCharacter(cohortName, minNumCharacter = 1)

  missing <- setdiff(cohortName, names(sap$cohorts))
  if (length(missing) > 0) {
    cli::cli_inform(c("!" = "Cohort names {missing} do not exist in sap."))
  }
  remaining <- setdiff(names(sap$cohorts), cohortName)
  sap$cohorts <- unclass(sap$cohorts)[remaining]

  return(validateSap(sap, validation = validation))
}

validateCohort <- function(x, version, call = parent.frame()) {
  x <- cohortArguments(x, call = call)
  if (!"inclusions" %in% names(x)) {
    x$inclusions <- list()
  }
  x <- validateInput(x, "omop_sap_cohort", version = version, extra = "error", call = call)

  x <- x |>
    purrr::imap(\(value, nm) {
      validateObject(value, "omop_sap_cohort", nm, version = version, call = call)
    })

  return(x)
}

validateBaseCohort <- function(x, nm, call, version) {
  x <- cohortArguments(x, call = call)
  type <- validateObject(x$cohort_type, "omop_sap_base_cohort", "cohort_type", version = version, call = call)
  x <- validateInput(
    x, "omop_sap_base_cohort", typeId = type,
    version = version, extra = "error", call = call
  )

  x <- x |>
    purrr::imap(\(value, nm) {
      if (nm == "cohort_type") {
        return(type)
      }
      validateObject(
        value, "omop_sap_base_cohort", nm,
        typeId = type, version = version, call = call
      )
    })

  return(x)
}

cohortArgumentNames <- function(x) {
  x <- gsub("([a-z0-9])([A-Z])", "\\1_\\2", x, perl = TRUE) |>
    tolower()

  return(x)
}

cohortArguments <- function(x, call = parent.frame()) {
  names(x) <- cohortArgumentNames(names(x))
  duplicates <- unique(names(x)[duplicated(names(x))])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated cohort fields: {duplicates}.", call = call)
  }

  return(x)
}

cohortByName <- function(sap, cohortName) {
  validateSapArgument(sap)
  omopgenerics::assertChoice(cohortName, names(sap$cohorts), length = 1, nm = "cohortName")

  return(sap$cohorts[[cohortName]])
}

#' @export
print.omop_sap_cohort <- function(x, ...) {
  cli_title("OMOP Cohorts")
  if (length(x) == 0) {
    cli::cli_inform(c(i = "{.emph No cohorts included in this study.}"))
  }
  x |>
    unclass() |>
    purrr::iwalk(\(cohort, name) {
      type <- cohort$base_cohort$cohort_type
      count <- length(cohort$inclusions)
      cli::cli_inform(c("*" = "{.strong {name}}: {type}, {count} inclusion criteria"))
    })

  invisible(x)
}

#' @export
`c.omop_sap_cohort` <- function(...) {
  cohorts <- list(...) |>
    unname() |>
    purrr::map(unclass) |>
    purrr::list_flatten(name_repair = "minimal")

  return(newSapCohort(cohorts))
}

#' @export
`[[<-.omop_sap_cohort` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1, minNumCharacter = 1)
  if (inherits(value, "omop_sap_cohort")) {
    if (length(value) != 1L) {
      cli::cli_abort("Only one cohort can be assigned at a time.")
    }
    value <- value[[1]]
  }
  cohorts <- unclass(x)
  cohorts[[i]] <- value

  return(newSapCohort(cohorts))
}

#' @export
`$<-.omop_sap_cohort` <- function(x, i, value) {
  x[[i]] <- value
  return(x)
}

#' @export
`[<-.omop_sap_cohort` <- function(x, i, value) {
  cli::cli_abort("Use `$` or `[[` to edit individual cohorts.")
}
