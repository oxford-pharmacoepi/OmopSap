#' Construct an ordered collection of data source modifications
#'
#' @description
#' Construct modifications from lists. Use [createSapDataSourceModification()]
#' to create a modification with named arguments and see the parameter tables
#' for each type. `sapTypeInfo("data_source_modification", "filter_type")` shows
#' the inputs for one type; omit the type to list all available modifications.
#'
#' @param x A named modification list, a list of modification lists, or an
#'   `omop_sap_data_source_modification` collection. Each modification contains
#'   a required `data_source_modification_type`, an optional `data_source_name`,
#'   and the parameters declared for that type in the installed YAML definition.
#'   Camel case parameter names are accepted and stored in snake case. Missing
#'   `data_source_name` defaults to `character()`, meaning all data sources.
#'
#' @details
#' The result is an unnamed, ordered collection. A modification's identifier is
#' its position: use `x[[1]]` to read the first modification. Input collection
#' names are discarded; repeated modifications remain separate. Combining
#' collections preserves their order. Removing a modification shifts subsequent
#' positions down by one. Use `x[[i]] <- value` to replace a step or append at
#' `length(x) + 1`; use `x[[i]] <- NULL` to remove it. Named (`$`) assignment and
#' subset (`[`) assignment are not supported.
#'
#' @return An object of class `omop_sap_data_source_modification`.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' modification <- newSapDataSourceModification(list(
#'   data_source_modification_type = "trim_observation_period",
#'   date_range = as.Date(c("2010-01-01", "2020-12-31"))
#' ))
#' modification
#'
#' modifications <- newSapDataSourceModification(list())
#' modifications
#'
newSapDataSourceModification <- function(x) {
  omopgenerics::assertList(x, na = TRUE)
  if (inherits(x, "omop_sap_data_source_modification")) {
    x <- unclass(x)
  } else if (!purrr::every(x, is.list) && any(c(
    "data_source_modification_type", "modification_type", "data_source_name"
  ) %in% modificationArgumentNames(names(x)))) {
    x <- list(x)
  }
  modifications <- x |>
    purrr::map(validateDataSourceModification) |>
    unname()
  modifications <- structure(modifications, class = c("omop_sap_data_source_modification", "list"))

  return(modifications)
}

#' Create a SAP data source modification
#'
#' @description
#' Create a modification with the arguments for its `modificationType`.
#' Use `sapTypeInfo("data_source_modification")` to list available types and
#' `sapTypeInfo("data_source_modification", "filter_type")` to see a type's
#' arguments, accepted inputs, and defaults. The same information is listed
#' below. Arguments without a default are required.
#'
#' @param modificationType Modification type, one of:
#' `r paste0("\"", schemaTypes("data_source_modification"), "\"", collapse = ", ")`.
#'   Each type selects its own set of parameters, defined in a YAML file under
#'   `inst/data_source_modifications/`.
#' @inheritParams dataSourceSelectionDoc
#' @param ... Named parameters for the selected `modificationType`, in camel
#'   case or snake case. The accepted names, input rules, and required
#'   parameters depend on `modificationType`; see the tables below or call
#'   `sapTypeInfo("data_source_modification", modificationType)`.
#'
#' @details
#' Parameters are stored as fields of the modification, using snake case.
#' Source acronyms, tables, and concept IDs are sorted for consistent storage;
#' the order of modifications in a collection is preserved.
#'
#' `r parameterDocumentation("data_source_modification")`
#'
#' @return An `omop_sap_data_source_modification` collection containing one step.
#' @seealso [newSapDataSourceModification()], [appendDataSourceModification()],
#'   [updateDataSourceModification()], [removeDataSourceModification()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' trim <- createSapDataSourceModification(
#'   "trim_observation_period", dateRange = c("2010-01-01", "2020-12-31")
#' )
#' trim
#'
#' filter <- createSapDataSourceModification(
#'   "filter_type", dataSourceName = "EDS", table = "drug_exposure",
#'   typeConceptId = c(32817L, 32818L)
#' )
#' filter
#'
#' modifications <- c(trim, filter)
#' modifications
#' modifications[[1]]
#'
createSapDataSourceModification <- function(modificationType,
                                          dataSourceName = character(),
                                          ...) {
  parameters <- modificationArguments(list(...))
  modification <- c(list(
    data_source_modification_type = modificationType,
    data_source_name = dataSourceName
  ), parameters)

  return(newSapDataSourceModification(modification))
}

#' Update a SAP data source modification by position
#'
#' @description
#' Change the type, data sources, or parameters of an existing modification.
#' See [createSapDataSourceModification()] for parameter tables, or use
#' `sapTypeInfo("data_source_modification", "filter_type")` to inspect one type.
#'
#' @param modificationId A single positive whole number identifying an existing
#'   modification by its position in `sap$data_source_modifications`.
#' @param ... Named fields to change: `modificationType`, `dataSourceName`, or
#'   parameters for the current or replacement modification type, as accepted
#'   by [createSapDataSourceModification()]. The accepted parameter names depend
#'   on `modificationType`. Snake case field names are also accepted.
#'   Unspecified fields are retained.
#'   When changing type, old type-specific parameters are discarded and all
#'   parameters required by the new type must be supplied.
#' @inheritParams sapDoc
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [appendDataSourceModification()], [removeDataSourceModification()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   dataSources = createSapDataSource("Example data source", "EDS"),
#'   dataSourceModifications = createSapDataSourceModification(
#'     "trim_observation_period", dateRange = c("2010-01-01", "2020-12-31")
#'   )
#' )
#' sap
#' sap$data_source_modifications
#'
#' sap <- sap |>
#'   updateDataSourceModification(1, dataSourceName = "EDS")
#' sap
#' sap$data_source_modifications
#'
updateDataSourceModification <- function(sap, modificationId, ..., validation = "none") {
  validateSapArgument(sap)
  modifications <- newSapDataSourceModification(sap$data_source_modifications)
  modificationId <- validateModificationPositions(modificationId, length(modifications))
  changes <- modificationArguments(list(...))
  if (length(changes) == 0) {
    return(validateSap(sap, validation = validation))
  }

  modification <- modifications[[modificationId]]
  if ("data_source_modification_type" %in% names(changes) &&
      !identical(changes$data_source_modification_type, modification$data_source_modification_type)) {
    modification <- modification[c("data_source_modification_type", "data_source_name")]
  }
  modification[names(changes)] <- changes
  modifications[[modificationId]] <- modification
  sap$data_source_modifications <- modifications

  return(validateSap(sap, validation = validation))
}

#' Append data source modifications to a SAP
#'
#' @description
#' Add modifications created with [createSapDataSourceModification()] or
#' [newSapDataSourceModification()] after the SAP's existing modifications.
#' See [createSapDataSourceModification()] for available types and arguments.
#'
#' @inheritParams sapComponentsDoc
#' @inheritParams sapDoc
#'
#' @details
#' New steps are appended in their supplied order. Repeated steps are retained.
#' Appending an empty collection leaves the SAP unchanged.
#'
#' @return The updated `omop_sap` object. The input objects are unchanged.
#' @seealso [updateDataSourceModification()], [removeDataSourceModification()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(study = createSapStudy("EUPAS1000000000"))
#' sap
#'
#' sap <- sap |>
#'   appendDataSourceModification(createSapDataSourceModification(
#'     "filter_type", table = "drug_exposure", typeConceptId = 32817L
#'   ))
#' sap
#' sap$data_source_modifications
#'
appendDataSourceModification <- function(sap, dataSourceModifications, validation = "none") {
  validateSapArgument(sap)
  if (!inherits(dataSourceModifications, "omop_sap_data_source_modification")) {
    cli::cli_abort(c(
      x = "{.arg dataSourceModifications} must be an {.cls omop_sap_data_source_modification} collection.",
      i = "Use {.fun createSapDataSourceModification} to create a modification."
    ))
  }
  if (length(dataSourceModifications) == 0) {
    return(validateSap(sap, validation = validation))
  }
  sap$data_source_modifications <- c(
    newSapDataSourceModification(sap$data_source_modifications), dataSourceModifications
  )

  return(validateSap(sap, validation = validation))
}

#' Remove data source modifications from a SAP by position
#'
#' @description
#' Remove one or more modifications from the SAP. See
#' [createSapDataSourceModification()] for the types and arguments used to
#' create replacement modifications.
#'
#' @param modificationId One or more positive whole-number positions to remove
#'   from `sap$data_source_modifications`. Positions refer to the original
#'   collection, before any removal; duplicates are removed once. Unknown
#'   positions are reported and skipped.
#' @inheritParams sapDoc
#'
#' @return The updated `omop_sap` object. The input object is unchanged. Removing
#'   every step leaves an empty `omop_sap_data_source_modification` collection.
#' @seealso [appendDataSourceModification()], [updateDataSourceModification()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   dataSourceModifications = createSapDataSourceModification(
#'     "filter_type", table = "drug_exposure", typeConceptId = 32817L
#'   )
#' )
#' sap
#' sap$data_source_modifications
#'
#' sap <- sap |>
#'   removeDataSourceModification(1)
#' sap
#' sap$data_source_modifications
#'
removeDataSourceModification <- function(sap, modificationId, validation = "none") {
  validateSapArgument(sap)
  modificationId <- validateModificationPositions(modificationId, multiple = TRUE)
  modifications <- newSapDataSourceModification(sap$data_source_modifications)
  missing <- setdiff(modificationId, seq_along(modifications))
  if (length(missing) > 0) {
    cli::cli_inform(c("!" = "Modification positions {missing} do not exist in sap."))
  }
  present <- intersect(modificationId, seq_along(modifications))
  if (length(present) == 0) {
    return(validateSap(sap, validation = validation))
  }
  sap$data_source_modifications <- structure(
    unclass(modifications)[-present], class = class(modifications)
  )

  return(validateSap(sap, validation = validation))
}

modificationArgumentNames <- function(x) {
  x <- gsub("([a-z0-9])([A-Z])", "\\1_\\2", x, perl = TRUE) |>
    tolower()
  x[x == "modification_type"] <- "data_source_modification_type"

  return(x)
}

modificationArguments <- function(x, call = parent.frame()) {
  omopgenerics::assertList(x, named = TRUE, na = TRUE, call = call)
  if (length(x) > 0 && (anyNA(names(x)) || any(!nzchar(names(x))))) {
    cli::cli_abort("Modification arguments must be named.", call = call)
  }
  names(x) <- modificationArgumentNames(names(x))
  duplicates <- unique(names(x)[duplicated(names(x))])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated modification fields: {duplicates}.", call = call)
  }

  return(x)
}

validateDataSourceModification <- function(x, call = parent.frame()) {
  x <- modificationArguments(x, call = call)
  commonFields <- dataSourceModificationDefinition$common_fields
  typeFields <- commonFields |>
    purrr::keep(\(field) identical(field$function_argument, "modificationType"))
  if (length(typeFields) != 1L) {
    cli::cli_abort("The shared modification definition must define one {.arg modificationType} field.", call = call)
  }
  typeField <- typeFields[[1]]
  if (!typeField$json_argument %in% names(x) && isTRUE(typeField$required)) {
    cli::cli_abort("{.arg {typeField$function_argument}} is a compulsory field.", call = call)
  }
  x[[typeField$json_argument]] <- validateField(
    x = x[[typeField$json_argument]],
    field = typeField$function_argument,
    required = typeField$required,
    input = typeField$input,
    call = call
  )
  type <- x[[typeField$json_argument]]
  commonFields <- commonFields |>
    purrr::discard(\(field) identical(field$json_argument, typeField$json_argument))
  commonNames <- purrr::map_chr(commonFields, "json_argument")
  for (field in commonFields) {
    if (!(field$json_argument %in% names(x)) && "default" %in% names(field)) {
      x[[field$json_argument]] <- as.character(unlist(field$default, use.names = FALSE))
    }
  }
  fields <- dataSourceModificationDefinitions[[type]]$fields
  parameterNames <- purrr::map_chr(fields, "json_argument")
  allFields <- c(list(typeField), commonFields, fields)
  allNames <- c(typeField$json_argument, commonNames, parameterNames)
  expected <- allNames
  requiredNames <- allNames[purrr::map_lgl(allFields, "required")]
  missing <- setdiff(requiredNames, names(x))
  extra <- setdiff(names(x), expected)
  if (length(missing) > 0) {
    missing <- allFields |>
      purrr::keep(\(field) isTRUE(field$required) && field$json_argument %in% missing) |>
      purrr::map_chr("function_argument")
    hint <- paste0('sapTypeInfo("data_source_modification", "', type, '")')
    cli::cli_abort(c(
      x = "Missing arguments for {.val {type}}: {.arg {missing}}.",
      i = "Use {.code {hint}} to see the arguments and defaults."
    ), call = call)
  }
  if (length(extra) > 0) {
    cli::cli_abort("Unexpected fields for {.val {type}}: {extra}.", call = call)
  }
  x[commonNames] <- purrr::map(commonFields, \(field) {
    validateField(
      x = x[[field$json_argument]],
      field = field$function_argument,
      required = field$required,
      input = field$input,
      call = call
    )
  })
  x[parameterNames] <- purrr::map(fields, \(field) {
    validateField(
      x = x[[field$json_argument]],
      field = field$function_argument,
      required = field$required,
      input = field$input,
      call = call
    )
  })

  return(x[expected])
}

validateModificationPositions <- function(x, size = NULL, multiple = FALSE,
                                          nm = "modificationId", call = parent.frame()) {
  if (!is.numeric(x) || length(x) == 0 || anyNA(x) ||
      any(!is.finite(x) | x < 1 | x != floor(x)) || (!multiple && length(x) != 1L)) {
    cli::cli_abort("{.arg {nm}} must contain positive whole-number positions.", call = call)
  }
  if (!is.null(size) && any(x > size)) {
    cli::cli_abort("{.arg {nm}} does not identify an existing modification position.", call = call)
  }

  return(unique(x))
}

#' @export
print.omop_sap_data_source_modification <- function(x, ...) {
  cli_title("Data Source Modifications")
  if (length(x) == 0) {
    cli::cli_inform(c("!" = "{.emph No Data Source Modifications included in this study.}"))
  }
  x |>
    unclass() |>
    purrr::iwalk(\(modification, index) {
      sources <- modification$data_source_name
      if (length(sources) > 0) {
        scope <- paste(sources, collapse = ", ")
      } else {
        scope <- "all data sources"
      }
      type <- modification$data_source_modification_type
      cli::cli_inform(c("*" = "{index}. {.strong {type}} ({scope})"))
    })

  invisible(x)
}

#' @export
`[[<-.omop_sap_data_source_modification` <- function(x, i, value) {
  size <- length(x) + as.integer(!is.null(value))
  validateModificationPositions(i, size, nm = "i")
  if (!is.null(value)) {
    value <- newSapDataSourceModification(value)
    if (length(value) != 1L) {
      cli::cli_abort("Only one data source modification can be assigned at a time.")
    }
    value <- value[[1]]
  }
  updated <- NextMethod()

  return(structure(unname(unclass(updated)), class = class(x)))
}

#' @export
`$<-.omop_sap_data_source_modification` <- function(x, i, value) {
  cli::cli_abort("Modifications have positional identifiers; use `[[` to edit a modification.")
}

#' @export
`[<-.omop_sap_data_source_modification` <- function(x, i, value) {
  cli::cli_abort("Use `[[` to edit individual data source modifications.")
}

#' @export
`c.omop_sap_data_source_modification` <- function(...) {
  modifications <- list(...) |>
    unname() |>
    purrr::map(\(x) unclass(newSapDataSourceModification(x))) |>
    purrr::list_flatten(name_repair = "minimal") |>
    newSapDataSourceModification()

  return(modifications)
}
