
#' Create a structured Statistical Analysis Plan
#'
#' This is a low-level constructor, please use [createSap()] for a user
#' friendly constructor.
#'
#' @param x A named R list containing the SAP fields.
#' @inheritParams sapSchemaVersionDoc
#' @param validate Whether to validate the complete SAP before returning it.
#'
#' @return An object of class `omop_sap`.
#' @export
#'
newSap <- function(x,
                   sapSchemaVersion = currentSapSchemaVersion(),
                   validate = TRUE) {
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertLogical(validate, length = 1)

  sap <- constructSap(x, version = sapSchemaVersion)

  if (validate) {
    validateSapReferences(sap)
  }

  sap
}

constructSap <- function(x,
                         version,
                         call = parent.frame()) {
  omopgenerics::assertList(x, named = TRUE, na = TRUE, call = call)
  if (!"sap_schema_version" %in% names(x)) {
    x$sap_schema_version <- version
  }
  if (!identical(as.character(x$sap_schema_version), version)) {
    cli::cli_abort(c(x = paste0("sap_schema_version must be ", version, ".")))
  }
  if (!"generated_at" %in% names(x)) {
    x$generated_at <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
  }

  x <- validateInput(x, "omop_sap", version = version, extra = "error", call = call)
  for (nm in names(x)) {
    x[nm] <- list(validateObject(x[[nm]], "omop_sap", nm, version = version, call = call))
  }
  structure(x, class = c("omop_sap", "list"))
}

# Field validation happens in constructSap(). These checks need the complete
# document, because references can point to another component.
validateSapReferences <- function(sap, call = parent.frame()) {
  checkReferences <- function(value, available, path) {
    missing <- setdiff(value, available)
    if (length(missing)) {
      cli::cli_abort("Undefined reference in {.field {path}}: {.val {missing}}.", call = call)
    }
  }
  for (index in seq_along(sap$data_source_modifications)) {
    checkReferences(
      sap$data_source_modifications[[index]]$data_source_name,
      names(sap$data_sources),
      paste0("data_source_modifications[", index, "].data_source_name")
    )
  }

  invisible(sap)
}

#' Create a complete SAP from its components
#'
#' @param study An `omop_sap_study` object.
#' @param dataSources An `omop_sap_data_source` collection or data source
#'   descriptions accepted by [newSapDataSource()].
#' @param dataSourceModifications An ordered collection accepted by
#'   [newSapDataSourceModification()].
#' @param codelists External `omopgenerics` codelist objects, a list of these
#'   objects, or a prepared `omop_sap_codelist` collection. Columns are cast to
#'   integer for `concept_id`, Date for `valid_start_date` and `valid_end_date`,
#'   logical for `excluded`, `descendants`, and `mapped`, and character for all
#'   other columns.
#' @param cohorts A named `omop_sap_cohort` collection, or a named list accepted
#'   by [newSapCohort()]. Each cohort contains one base cohort and an ordered
#'   collection of inclusion criteria.
#' @param analyses A named `omop_sap_analysis` collection, or a named list
#'   accepted by [newSapAnalysis()]. Each analysis name must be unique.
#' @param validate Whether to check the complete SAP, including references.
#'   Component input and value validation always run. With `FALSE`, unresolved
#'   references are permitted while assembling the SAP. Use `newSap()` with
#'   `validate = TRUE` to check them before exporting.
#'
#' @return An object of class `omop_sap`.
#' @export
#'
#' @examples
#' library(shinySAP)
#' library(omopgenerics)
#'
#' # create study metadata
#' study <- createStudySap(studyId = "EUPAS00000000")
#' study
#'
#' # create data source
#' dataSource <- createSapDataSource(
#'   dataSourceName = "Example data",
#'   dataSourceAcronym = "ED"
#' )
#'
#' # create codelists
#' codelists <- newCodelist(list(
#'   acetaminophen = c(1125315L, 1127078L, 1127433L, 19133768L, 40162522L)
#' ))
#' codelists
#'
#' # create cohorts
#' cohorts <- createSapCohort(
#'   cohortName = "acetaminophen_users",
#'   cohortType = "concept",
#'   conceptSet = "acetaminophen"
#' )
#'
#' sap <- createSap(
#'   study = study,
#'   dataSources = dataSource,
#'   codelists = codelists,
#'   cohorts = cohorts
#' )
#' sap
#'
createSap <- function(study,
                      dataSources = list(),
                      dataSourceModifications = list(),
                      codelists = list(),
                      cohorts = list(),
                      analyses = list(),
                      validate = TRUE) {
  # input validation is done inside `newSap()`
  list(
    study = study,
    data_sources = dataSources,
    data_source_modifications = dataSourceModifications,
    codelists = codelists,
    cohorts = cohorts,
    analyses = analyses
  ) |>
    newSap(validate = validate)
}

#' @export
print.omop_sap <- function(x, ...) {
  print(x$study, description = FALSE)
  print(x$data_sources)
  print(x$codelists)
  print(x$cohorts)
  print(x$analyses)

  invisible(x)
}

#' @export
`[<-.omop_sap` <- function(x, i, value) {
  cli::cli_abort(c(x = "Use `$` or `[[` to edit individual sap fields."))
}

#' @export
`[[<-.omop_sap` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1)
  version <- x$sap_schema_version
  value <- validateObject(value, "omop_sap", i, version = version)
  # Selecting a schema is a migration, not an ordinary field edit.
  if (i == "sap_schema_version" && !identical(value, version)) {
    cli::cli_abort("Use `changeSapSchemaVersion()` to change the schema version.")
  }
  out <- unclass(x)
  out[i] <- list(value)
  structure(out, class = class(x))
}

#' @export
`$<-.omop_sap` <- function(x, i, value) {
  x[[i]] <- value
  x
}
