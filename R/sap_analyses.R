#' Create and edit SAP analyses
#'
#' @description
#' Create named analyses or edit the analyses stored in a SAP. The analysis type
#' determines which additional arguments are accepted by [createSapAnalysis()]
#' and [updateAnalysis()].
#'
#' Use `sapTypeInfo("analysis")` to list available types. Supply a type as its
#' second argument to see the arguments, accepted inputs, and defaults for that
#' analysis. The same information is listed below. Arguments without a default
#' are required; omitted arguments with defaults use those values.
#'
#' @param x A named list of analyses or an `omop_sap_analysis` collection. Each
#'   analysis contains `analysis_type`, `data_source_name`, and the parameters
#'   declared for its type. Missing `data_source_name` defaults to `character()`,
#'   meaning all data sources. The collection names are the analysis names and
#'   must be unique.
#' @param analysisName An analysis name, supplied as a single non-empty string.
#'   [removeAnalysis()] also accepts a character vector of names. Names identify
#'   entries in `sap$analyses` and must be unique within a SAP.
#' @param analysisType Analysis type, one of:
#' `r paste0("\"", schemaTypes("analysis"), "\"", collapse = ", ")`.
#' @param ... Named parameters for the selected `analysisType`, in camel case
#'   or snake case. Accepted names, input rules, and required parameters depend
#'   on `analysisType`; see the tables below or call
#'   `sapTypeInfo("analysis", analysisType)`. Omitted parameters use the
#'   defaults shown below. Updates retain unspecified parameters. Changing
#'   `analysisType` discards the previous parameters;
#'   supply all parameters required by the new type. Updates can also change
#'   `dataSourceName`, which is retained when changing type unless supplied.
#' @inheritParams sapSchemaVersionDoc
#' @inheritParams sapDoc
#' @inheritParams dataSourceSelectionDoc
#' @inheritParams sapComponentsDoc
#'
#' @details
#' Shared analysis fields are defined in `analysis.yaml`; each analysis type's
#' parameters are defined in a YAML file under `inst/analyses/`.
#' Parameters marked as required must be supplied. Stored parameter names use
#' snake case.
#' Cohort parameters accept one or more unique names of cohorts in the SAP.
#' [checkSap()] checks reference consistency after components are assembled.
#'
#' Analyses are sorted by name. Append rejects duplicate names; update edits an
#' existing analysis. Removal reports unknown names and skips them.
#'
#' `r parameterDocumentation("analysis")`
#'
#' @return Constructors return an `omop_sap_analysis` collection. Update, append,
#'   and remove return the updated `omop_sap` object.
#' @name sapAnalyses
#'
#' @examples
#' library(OmopSap)
#'
#' incidence <- createSapAnalysis(
#'   analysisName = "incidence",
#'   analysisType = "incidence",
#'   denominatorCohortName = "population",
#'   outcomeCohortName = "cases"
#' )
#' incidence
#'
#' cohorts <- c(
#'   createSapCohort("population", "denominator"),
#'   createSapCohort("cases", "death")
#' )
#' sap <- createSap(
#'   createSapStudy("EUPAS00000000"), cohorts = cohorts, analyses = incidence
#' )
#' sap <- sap |>
#'   updateAnalysis("incidence", interval = "months") |>
#'   appendAnalysis(createSapAnalysis(
#'     analysisName = "prevalence",
#'     analysisType = "point_prevalence",
#'     denominatorCohortName = "population",
#'     outcomeCohortName = "cases"
#'   )) |>
#'   removeAnalysis("prevalence")
#' sap$analyses
#'
NULL

#' @rdname sapAnalyses
#' @export
newSapAnalysis <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertList(x, na = TRUE)
  x <- unclass(x)
  if (length(x) == 0) {
    x <- list()
  }

  # analysis names identify entries, as with cohorts and codelists
  if (length(x) > 0) {
    omopgenerics::assertCharacter(
      names(x), length = length(x), unique = TRUE,
      minNumCharacter = 1, nm = "analysisName"
    )
  }

  # validate each analysis and keep a consistent name order
  analyses <- x |>
    purrr::map(validateAnalysis)
  analyses <- analyses[sort(names(analyses))]
  analyses <- structure(analyses, class = c("omop_sap_analysis", "list"))

  return(analyses)
}

#' @rdname sapAnalyses
#' @export
createSapAnalysis <- function(analysisName,
                              analysisType,
                              dataSourceName = character(),
                              ...) {
  omopgenerics::assertCharacter(analysisName, length = 1, minNumCharacter = 1)
  analysis <- c(list(
    analysis_type = analysisType,
    data_source_name = dataSourceName
  ), analysisArguments(list(...)))
  analyses <- list(analysis) |>
    rlang::set_names(analysisName)

  return(newSapAnalysis(analyses))
}

#' @rdname sapAnalyses
#' @export
updateAnalysis <- function(sap, analysisName, ..., validation = "none") {
  validateSapArgument(sap)
  omopgenerics::assertChoice(analysisName, names(sap$analyses), length = 1, nm = "analysisName")
  analysis <- sap$analyses[[analysisName]]
  changes <- analysisArguments(list(...))
  if (length(changes) == 0) {
    return(validateSap(sap, validation = validation))
  }

  # keep existing parameters unless the analysis type changes
  if ("analysis_type" %in% names(changes) &&
      !identical(changes$analysis_type, analysis$analysis_type)) {
    analysis <- analysis[c("analysis_type", "data_source_name")]
  }
  analysis[names(changes)] <- changes
  sap$analyses[[analysisName]] <- analysis

  return(validateSap(sap, validation = validation))
}

#' @rdname sapAnalyses
#' @export
appendAnalysis <- function(sap, analyses, validation = "none") {
  validateSapArgument(sap)
  if (!inherits(analyses, "omop_sap_analysis")) {
    cli::cli_abort(c(
      x = "{.arg analyses} must be an {.cls omop_sap_analysis} collection.",
      i = "Use {.fun createSapAnalysis} to create an analysis."
    ))
  }
  if (length(analyses) == 0) {
    return(validateSap(sap, validation = validation))
  }

  sap$analyses <- c(unclass(sap$analyses), unclass(analyses))

  return(validateSap(sap, validation = validation))
}

#' @rdname sapAnalyses
#' @export
removeAnalysis <- function(sap, analysisName, validation = "none") {
  validateSapArgument(sap)
  omopgenerics::assertCharacter(analysisName, minNumCharacter = 1)

  missing <- setdiff(analysisName, names(sap$analyses))
  if (length(missing) > 0) {
    cli::cli_inform(c("!" = "Analysis names {missing} do not exist in sap."))
  }
  remaining <- setdiff(names(sap$analyses), analysisName)
  sap$analyses <- unclass(sap$analyses)[remaining]

  return(validateSap(sap, validation = validation))
}

validateAnalysis <- function(x, call = parent.frame()) {
  x <- analysisArguments(x, call = call)
  typeField <- analysisDefinition$common_fields[[1]]
  if (!typeField$json_argument %in% names(x) && isTRUE(typeField$required)) {
    cli::cli_abort("{.arg {typeField$function_argument}} is a compulsory field.", call = call)
  }
  type <- validateField(
    x = x[[typeField$json_argument]],
    field = typeField$function_argument,
    required = typeField$required,
    input = typeField$input,
    call = call
  )
  commonFields <- analysisDefinition$common_fields[-1]
  fields <- c(commonFields, analysisDefinitions[[type]]$fields)
  allFields <- c(list(typeField), fields)
  expected <- purrr::map_chr(allFields, "json_argument")
  missing <- allFields |>
    purrr::keep(\(field) isTRUE(field$required) && !field$json_argument %in% names(x)) |>
    purrr::map_chr("function_argument")
  if (length(missing) > 0) {
    hint <- paste0('sapTypeInfo("analysis", "', type, '")')
    cli::cli_abort(c(
      x = "Missing arguments for {.val {type}}: {.arg {missing}}.",
      i = "Use {.code {hint}} to see the arguments and defaults."
    ), call = call)
  }
  extra <- setdiff(names(x), expected)
  if (length(extra) > 0) {
    cli::cli_abort("Unexpected fields for {.val {type}}: {extra}.", call = call)
  }
  x[[typeField$json_argument]] <- type
  x <- purrr::reduce(fields, \(result, field) {
    argument <- field$json_argument
    if (!argument %in% names(result) && "default" %in% names(field)) {
      result[argument] <- list(field$default)
    }
    value <- result[[argument]]
    if (is.null(value) && !isTRUE(field$required) && "default" %in% names(field)) {
      return(result)
    }
    result[[argument]] <- validateField(
      x = value,
      field = field$function_argument,
      required = field$required,
      input = field$input,
      call = call
    )
    return(result)
  }, .init = x)

  return(x[expected])
}

analysisArgumentNames <- function(x) {
  x <- gsub("([a-z0-9])([A-Z])", "\\1_\\2", x, perl = TRUE) |>
    tolower()

  return(x)
}

analysisArguments <- function(x, call = parent.frame()) {
  names(x) <- analysisArgumentNames(names(x))
  duplicates <- unique(names(x)[duplicated(names(x))])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated analysis fields: {duplicates}.", call = call)
  }

  return(x)
}

#' @export
print.omop_sap_analysis <- function(x, ...) {
  cli_title("OMOP Analyses")
  if (length(x) == 0) {
    cli::cli_inform(c(i = "{.emph No analyses included in this study.}"))
  }
  x |>
    unclass() |>
    purrr::iwalk(\(analysis, name) {
      type <- analysis$analysis_type
      cli::cli_inform(c("*" = "{.strong {name}}: {type}"))
    })

  invisible(x)
}

#' @export
`c.omop_sap_analysis` <- function(...) {
  analyses <- list(...) |>
    unname() |>
    purrr::map(unclass) |>
    purrr::list_flatten(name_repair = "minimal")

  return(newSapAnalysis(analyses))
}

#' @export
`[[<-.omop_sap_analysis` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1, minNumCharacter = 1)
  if (inherits(value, "omop_sap_analysis")) {
    if (length(value) != 1L) {
      cli::cli_abort("Only one analysis can be assigned at a time.")
    }
    value <- value[[1]]
  }
  analyses <- unclass(x)
  analyses[[i]] <- value

  return(newSapAnalysis(analyses))
}

#' @export
`$<-.omop_sap_analysis` <- function(x, i, value) {
  x[[i]] <- value
  return(x)
}

#' @export
`[<-.omop_sap_analysis` <- function(x, i, value) {
  cli::cli_abort("Use `$` or `[[` to edit individual analyses.")
}
