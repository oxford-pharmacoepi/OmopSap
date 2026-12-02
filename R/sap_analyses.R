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
#' @param analysisName An analysis name. Removal accepts more than one name.
#' @param analysisType Analysis type, one of:
#' `r paste0("\"", schemaTypes("analysis"), "\"", collapse = ", ")`.
#' @param dataSourceName Character vector of data source acronyms. Values must be
#'   unique and non-empty. The default, `character()`, means all data sources.
#' @param analyses An analysis collection created with [createSapAnalysis()].
#' @param sap An `omop_sap` object.
#' @param ... Named analysis parameters in camel case or snake case. Omitted
#'   parameters use the defaults shown below. Updates retain unspecified
#'   parameters. Changing `analysisType` discards the previous parameters;
#'   supply all parameters required by the new type. Updates can also change
#'   `dataSourceName`, which is retained when changing type unless supplied.
#' @inheritParams sapSchemaVersionDoc
#' @inheritParams validateSap
#'
#' @details
#' Analysis parameters and their defaults are defined in `analysis.csv`.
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
#' library(shinySAP)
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
#'   createStudySap("EUPAS00000000"), cohorts = cohorts, analyses = incidence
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

  # analysis names identify entries, as with cohorts and codelists
  if (length(x) > 0) {
    omopgenerics::assertCharacter(
      names(x), length = length(x), unique = TRUE,
      minNumCharacter = 1, nm = "analysisName"
    )
  }

  # validate each analysis and keep a consistent name order
  analyses <- x |>
    purrr::map(\(analysis) validateAnalysis(analysis, version = sapSchemaVersion))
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
    purrr::set_names(analysisName)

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

validateAnalysis <- function(x, version, call = parent.frame()) {
  x <- analysisArguments(x, call = call)
  type <- validateObject(x$analysis_type, "omop_sap_analysis", "analysis_type", version = version, call = call)
  x <- validateInput(
    x, "omop_sap_analysis", typeId = type,
    version = version, extra = "error", call = call
  )

  x <- x |>
    purrr::imap(\(value, nm) {
      if (nm == "analysis_type") {
        return(value)
      }
      validateObject(
        value, "omop_sap_analysis", nm,
        typeId = type, version = version, call = call
      )
    })

  return(x)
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
