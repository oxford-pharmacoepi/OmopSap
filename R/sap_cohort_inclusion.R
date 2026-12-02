#' Construct an ordered collection of cohort inclusion criteria
#'
#' @description
#' Construct inclusion criteria from lists. Use [createSapCohortInclusion()] to
#' create a criterion with named arguments and see the parameter tables for
#' each type. `sapTypeInfo("cohort_inclusion", "require_age")` shows the inputs
#' for one type; omit the type to list all available inclusion types.
#'
#' @param x A named inclusion list, a list of inclusion lists, or an
#'   `omop_sap_cohort_inclusion` collection. Each inclusion contains
#'   `inclusion_type` and the parameters declared for its type in
#'   `cohort_inclusion.csv`. Camel case parameter names are accepted and stored
#'   in snake case. Omitted parameters use their defaults from the CSV.
#' @inheritParams sapSchemaVersionDoc
#'
#' @details
#' Criteria are stored in their supplied order, without names. Their identifiers
#' are their positions: `x[[1]]` is the first criterion. Removing a criterion
#' shifts subsequent positions down by one. An empty list means no criteria.
#'
#' @return An `omop_sap_cohort_inclusion` collection.
#' @seealso [createSapCohortInclusion()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' inclusions <- newSapCohortInclusion(list(
#'   inclusion_type = "require_age", age_range = c(18, 65)
#' ))
#' inclusions
#'
newSapCohortInclusion <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertList(x, na = TRUE)

  # accept a single criterion or an ordered collection
  if (inherits(x, "omop_sap_cohort_inclusion")) {
    x <- unclass(x)
  } else if ("inclusion_type" %in% cohortArgumentNames(names(x))) {
    x <- list(x)
  }

  # validate each criterion using its type-specific fields
  x <- x |>
    purrr::map(\(inclusion) validateCohortInclusion(inclusion, version = sapSchemaVersion)) |>
    unname()
  x <- structure(x, class = c("omop_sap_cohort_inclusion", "list"))

  return(x)
}

#' Create a cohort inclusion criterion
#'
#' @description
#' Create an inclusion criterion with the arguments for its `inclusionType`.
#' Use `sapTypeInfo("cohort_inclusion")` to list available types and
#' `sapTypeInfo("cohort_inclusion", "require_age")` to see a type's arguments,
#' accepted inputs, and defaults. The same information is listed below.
#' Arguments without a default are required; omitted arguments with defaults
#' use those values.
#'
#' @param inclusionType Inclusion type, one of:
#' `r paste0("\"", schemaTypes("cohort_inclusion"), "\"", collapse = ", ")`.
#' @param ... Named parameters, in camel case or snake case. See the parameters
#'   and defaults for each type below.
#'
#' @details
#' Parameters are defined in `cohort_inclusion.csv`.
#'
#' `r parameterDocumentation("cohort_inclusion")`
#'
#' @return An `omop_sap_cohort_inclusion` collection containing one criterion.
#' @seealso [appendCohortInclusion()], [updateCohortInclusion()],
#'   [removeCohortInclusion()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' age <- createSapCohortInclusion(
#'   "require_age", ageRange = c(18, 65)
#' )
#' sex <- createSapCohortInclusion("require_sex", sex = "Female")
#' inclusions <- c(age, sex)
#' inclusions
#'
createSapCohortInclusion <- function(inclusionType, ...) {
  parameters <- cohortArguments(list(...))
  x <- c(list(inclusion_type = inclusionType), parameters)

  return(newSapCohortInclusion(x))
}

#' Update a cohort inclusion criterion by position
#'
#' @description
#' Change the type or parameters of an existing inclusion criterion. See
#' [createSapCohortInclusion()] for parameter tables, or use
#' `sapTypeInfo("cohort_inclusion", "require_age")` to inspect one type.
#'
#' @param sap An `omop_sap` object.
#' @param cohortName Name of an existing cohort in the SAP.
#' @param inclusionId A single positive whole-number position identifying an
#'   existing criterion in the cohort.
#' @param ... Named fields to change, in camel case or snake case. Unspecified
#'   fields are retained. When changing `inclusionType`, old parameters are
#'   discarded and all parameters required by the new type must be supplied.
#' @inheritParams checkSap
#'
#' @return The updated `omop_sap` object.
#' @seealso [appendCohortInclusion()], [removeCohortInclusion()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   cohorts = createSapCohort("deaths", "death", inclusions =
#'     createSapCohortInclusion("require_sex", sex = "Female"))
#' )
#' sap <- sap |>
#'   updateCohortInclusion("deaths", 1, sex = "Male")
#' sap$cohorts$deaths$inclusions
#'
updateCohortInclusion <- function(sap, cohortName, inclusionId, ..., validation = "none") {
  cohort <- cohortByName(sap, cohortName)
  inclusions <- unclass(cohort$inclusions)
  inclusionId <- validateInclusionPositions(inclusionId, length(inclusions))
  changes <- cohortArguments(list(...))
  if (length(changes) == 0) {
    return(validateSap(sap, validation = validation))
  }

  # keep existing parameters unless the type changes
  inclusion <- inclusions[[inclusionId]]
  if ("inclusion_type" %in% names(changes) &&
      !identical(changes$inclusion_type, inclusion$inclusion_type)) {
    inclusion <- inclusion["inclusion_type"]
  }
  inclusion[names(changes)] <- changes
  inclusions[[inclusionId]] <- inclusion

  # assigning the cohort applies its shared constructor
  cohort$inclusions <- inclusions
  sap$cohorts[[cohortName]] <- cohort

  return(validateSap(sap, validation = validation))
}

#' Append inclusion criteria to a cohort
#'
#' @description
#' Add criteria created with [createSapCohortInclusion()] or
#' [newSapCohortInclusion()] after the cohort's existing criteria. See
#' [createSapCohortInclusion()] for available types and their arguments.
#'
#' @param sap An `omop_sap` object.
#' @param cohortName Name of an existing cohort in the SAP.
#' @param inclusions An `omop_sap_cohort_inclusion` collection created with
#'   [createSapCohortInclusion()] or [newSapCohortInclusion()].
#' @inheritParams checkSap
#'
#' @details
#' Criteria are appended in their supplied order. Repeated criteria are retained.
#' Appending an empty collection leaves the SAP unchanged.
#'
#' @return The updated `omop_sap` object.
#' @seealso [updateCohortInclusion()], [removeCohortInclusion()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   cohorts = createSapCohort("deaths", "death")
#' )
#' sap <- sap |>
#'   appendCohortInclusion("deaths", createSapCohortInclusion(
#'     "require_age", ageRange = c(18, Inf)
#'   ))
#' sap$cohorts$deaths$inclusions
#'
appendCohortInclusion <- function(sap, cohortName, inclusions, validation = "none") {
  cohort <- cohortByName(sap, cohortName)
  if (!inherits(inclusions, "omop_sap_cohort_inclusion")) {
    cli::cli_abort(c(
      x = "{.arg inclusions} must be an {.cls omop_sap_cohort_inclusion} collection.",
      i = "Use {.fun createSapCohortInclusion} to create inclusion criteria."
    ))
  }
  if (length(inclusions) == 0) {
    return(validateSap(sap, validation = validation))
  }

  cohort$inclusions <- c(unclass(cohort$inclusions), unclass(inclusions))
  sap$cohorts[[cohortName]] <- cohort

  return(validateSap(sap, validation = validation))
}

#' Remove cohort inclusion criteria by position
#'
#' @description
#' Remove one or more criteria from a cohort. See [createSapCohortInclusion()] for
#' the inclusion types and arguments used to create replacement criteria.
#'
#' @param sap An `omop_sap` object.
#' @param cohortName Name of an existing cohort in the SAP.
#' @param inclusionId One or more positive whole-number positions to remove.
#'   Positions refer to the original collection; duplicates are removed once.
#'   Unknown positions are reported and skipped.
#' @inheritParams checkSap
#'
#' @details
#' Remaining criteria keep their order and are numbered consecutively from one.
#' Removing every criterion leaves an empty inclusion collection.
#'
#' @return The updated `omop_sap` object.
#' @seealso [appendCohortInclusion()], [updateCohortInclusion()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   cohorts = createSapCohort("deaths", "death", inclusions =
#'     createSapCohortInclusion("require_sex", sex = "Female"))
#' )
#' sap <- sap |>
#'   removeCohortInclusion("deaths", 1)
#' sap$cohorts$deaths$inclusions
#'
removeCohortInclusion <- function(sap, cohortName, inclusionId, validation = "none") {
  cohort <- cohortByName(sap, cohortName)
  inclusionId <- validateInclusionPositions(inclusionId, multiple = TRUE)
  inclusions <- unclass(cohort$inclusions)

  missing <- setdiff(inclusionId, seq_along(inclusions))
  if (length(missing) > 0) {
    cli::cli_inform(c("!" = "Inclusion positions {missing} do not exist in cohort {.val {cohortName}}."))
  }
  present <- intersect(inclusionId, seq_along(inclusions))
  if (length(present) == 0) {
    return(validateSap(sap, validation = validation))
  }

  cohort$inclusions <- inclusions[-present]
  sap$cohorts[[cohortName]] <- cohort

  return(validateSap(sap, validation = validation))
}

validateCohortInclusion <- function(x, version, call = parent.frame()) {
  x <- cohortArguments(x, call = call)
  type <- validateObject(
    x$inclusion_type, "omop_sap_cohort_inclusion", "inclusion_type",
    version = version, call = call
  )
  x <- validateInput(
    x, "omop_sap_cohort_inclusion", typeId = type,
    version = version, extra = "error", call = call
  )
  x <- x |>
    purrr::imap(\(value, nm) {
      if (nm == "inclusion_type") {
        return(value)
      }
      validateObject(
        value, "omop_sap_cohort_inclusion", nm,
        typeId = type, version = version, call = call
      )
    })

  return(x)
}

validateInclusionPositions <- function(x, size = NULL, multiple = FALSE,
                                        nm = "inclusionId", call = parent.frame()) {
  if (!is.numeric(x) || length(x) == 0 || anyNA(x) ||
      any(!is.finite(x) | x < 1 | x != floor(x)) || (!multiple && length(x) != 1L)) {
    cli::cli_abort("{.arg {nm}} must contain positive whole-number positions.", call = call)
  }
  if (!is.null(size) && any(x > size)) {
    cli::cli_abort("{.arg {nm}} does not identify an existing inclusion position.", call = call)
  }

  return(unique(x))
}

#' @export
print.omop_sap_cohort_inclusion <- function(x, ...) {
  cli_title("Cohort Inclusion Criteria")
  if (length(x) == 0) {
    cli::cli_inform(c(i = "{.emph No inclusion criteria.}"))
  }
  x |>
    unclass() |>
    purrr::iwalk(\(inclusion, index) {
      type <- inclusion$inclusion_type
      cli::cli_inform(c("*" = "{index}. {.strong {type}}"))
    })

  invisible(x)
}

#' @export
`c.omop_sap_cohort_inclusion` <- function(...) {
  inclusions <- list(...) |>
    unname() |>
    purrr::map(unclass) |>
    purrr::list_flatten(name_repair = "minimal") |>
    newSapCohortInclusion()

  return(inclusions)
}

#' @export
`[[<-.omop_sap_cohort_inclusion` <- function(x, i, value) {
  size <- length(x) + as.integer(!is.null(value))
  validateInclusionPositions(i, size, nm = "i")
  if (!is.null(value)) {
    value <- newSapCohortInclusion(value)
    if (length(value) != 1L) {
      cli::cli_abort("Only one inclusion criterion can be assigned at a time.")
    }
    value <- value[[1]]
  }
  updated <- NextMethod()

  return(structure(unname(unclass(updated)), class = class(x)))
}

#' @export
`$<-.omop_sap_cohort_inclusion` <- function(x, i, value) {
  cli::cli_abort("Inclusion criteria have positional identifiers; use `[[` to edit a criterion.")
}

#' @export
`[<-.omop_sap_cohort_inclusion` <- function(x, i, value) {
  cli::cli_abort("Use `[[` to edit individual inclusion criteria.")
}
