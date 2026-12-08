#' Inspect SAP schema metadata
#'
#' Return the compiled schema fields or registered types for a component.
#'
#' @param component A component name from the SAP schema, such as `"study"`,
#'   `"cohort"`, or `"analysis"`.
#' @param type A type name. For a component with registered types, `NULL` lists
#'   the available types; supply a type to inspect its fields.
#' @inheritParams sapSchemaVersionDoc
#'
#' @section Input types:
#' * `character1`: one character string.
#' * `codelist_name`: one codelist name in the SAP.
#' * `cohort_name`: one cohort name; `cohort_names`: one or more unique cohort
#'   names in the SAP.
#' * `source_names`: data source acronyms; `character()` means all data sources.
#' * `logical1`: `TRUE` or `FALSE`.
#' * `interval`: two ordered numbers; infinite bounds are allowed.
#' * `intervals`: a list of intervals.
#' * `date_range`: two ordered dates; `NA` leaves a bound open.
#' * `positive_integer`: one non-negative whole number; `Inf` is allowed.
#' * `integer`: one whole number; `Inf` is allowed.
#' * `date`: one date.
#' * `strata`: a list of non-empty character vectors naming grouping columns.
#' * `time_interval`: `"weeks"`, `"months"`, `"quarters"`, `"years"`, or
#'   `"overall"`; `prevalence_interval` excludes `"overall"`.
#' * `time_point`: `"start"`, `"middle"`, or `"end"`.
#' * `level`: `"person"` or `"record"`.
#' * `sex`, `sex1`, `cohort_exit`, and `cohort_overlap`: choices shown in the
#'   argument description.
#' * `omop_tables`: OMOP clinical table names.
#' * `omop_type_concept_ids`: positive whole-number OMOP type concept IDs.
#'
#' Reference names are checked by [checkSap()] after components are assembled
#' into a SAP.
#'
#' @return A tibble of registered types or schema fields. Field metadata includes
#'   the stored argument name, input type, description, required status, and
#'   parsed default value, when available.
#' @export
#'
#' @examples
#' sapSchemaInfo("analysis")
#' sapSchemaInfo("analysis", "incidence")
#' sapSchemaInfo("study")
#'
sapSchemaInfo <- function(component,
                          type = NULL,
                          sapSchemaVersion = currentSapSchemaVersion()) {
  version <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertCharacter(component, length = 1)
  registry <- sapComponentRegistry[[version]]
  omopgenerics::assertChoice(component, registry$object, length = 1)
  typeComponent <- if (component == "base_cohort") "cohort" else component
  types <- sapTypes[[version]] |>
    dplyr::as_tibble() |>
    dplyr::filter(.data$object == .env$typeComponent)
  omopgenerics::assertChoice(type, types$type_id, length = 1, null = TRUE)
  if (is.null(type) && nrow(types) > 0) {
    return(types)
  }
  if (component == "cohort") {
    component <- "base_cohort"
  }

  if (component == "data_source_modification") {
    fields <- dplyr::tibble(
      argument = c("data_source_modification_type", "data_source_name"),
      type = c("modification_type", "source_names"),
      default = c(NA_character_, "character()"),
      default_value = list(NULL, character()),
      description = c("Data source modification type.", "Data source acronyms; empty means all."),
      required = c(TRUE, FALSE)
    )
    if (!is.null(type)) {
      parameters <- sapSchema[[version]][["omop_sap_data_source_modification"]] |>
        dplyr::as_tibble() |>
        dplyr::filter(.data$type == .env$type) |>
        dplyr::transmute(
          argument = modificationArgumentNames(.data$parameter),
          type = .data$value,
          description = .data$description
        )
      fields <- dplyr::bind_rows(fields, parameters)
    }
  } else {
    fields <- componentValidationSchema(component, version = version, typeId = type)
  }

  if (!"default" %in% names(fields)) {
    fields$default <- NA_character_
  }
  if (!"default_value" %in% names(fields)) {
    fields$default_value <- rep(list(NULL), nrow(fields))
  }
  if (!"description" %in% names(fields)) {
    fields$description <- NA_character_
  }
  if (!"required" %in% names(fields)) {
    fields$required <- is.na(fields$default)
  } else {
    fields$required[is.na(fields$required)] <- is.na(fields$default[is.na(fields$required)])
  }
  return(fields)
}

