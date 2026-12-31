#' Discover SAP types and their arguments
#'
#' List the available types for a component, or inspect the arguments, defaults,
#' and input descriptions for one type. This uses the same component definitions
#' as the component help pages.
#'
#' @param component One of `"cohort"`, `"cohort_inclusion"`,
#'   `"data_source_modification"`, or `"analysis"`.
#' @param type A type name. With `NULL`, list the available types.
#' @inheritParams sapSchemaVersionDoc
#'
#' @details
#' The argument information describes type-specific parameters supplied through `...`.
#' Common arguments such as `cohortName`, `analysisName`, and `dataSourceName` are
#' documented in the corresponding constructor. A default shown as `Required`
#' means the argument must be supplied. Omitted arguments with defaults receive
#' those values when the component is constructed.
#'
#' @section Input types:
#' * `character`: one or more character strings; `text` joins multiple strings
#'   with newline characters.
#' * `numeric`: one or more numeric values, with field-specific constraints.
#' * `date`: one or more dates; field constraints can define a date range.
#' * `choice`: one or more values selected from the field's listed choices.
#' * `concept_id`: positive whole-number concept identifiers.
#' * `character1`: one character string.
#' * `codelist_name`: one codelist name in the SAP.
#' * `cohort_name`: one cohort name; `cohort_names`: one or more unique cohort
#'   names in the SAP.
#' * `source_name`: one or more data source acronyms; `character()` means all
#'   data sources.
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
#' @return Invisibly, a tibble with `type` and `label` when `type = NULL`,
#'   or `argument`, `type`, `default`, and `description` for a selected type.
#'   In the returned argument table, `NA` in `default` means required.
#' @seealso [createSapCohort()], [createSapCohortInclusion()],
#'   [createSapDataSourceModification()], [createSapAnalysis()]
#'
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sapTypeInfo("cohort")
#' sapTypeInfo("cohort", "concept")
#' sapTypeInfo("cohort_inclusion", "require_age")
#' sapTypeInfo("data_source_modification", "filter_type")
#' sapTypeInfo("analysis", "incidence")
#'
sapTypeInfo <- function(component,
                        type = NULL,
                        sapSchemaVersion = currentSapSchemaVersion()) {
  version <- validateSapSchemaVersion(sapSchemaVersion)
  titles <- c(
    cohort = "Cohort Types", cohort_inclusion = "Cohort Inclusion Types",
    data_source_modification = "Data Source Modification Types",
    analysis = "Analysis Types"
  )
  omopgenerics::assertChoice(component, names(titles), length = 1)
  if (identical(component, "data_source_modification")) {
    types <- purrr::imap_dfr(dataSourceModificationDefinitions, \(definition, typeId) {
      dplyr::tibble(type = typeId, label = definition$title)
    })
  } else {
    types <- sapTypes[[version]] |>
      dplyr::as_tibble() |>
      dplyr::filter(.data$object == .env$component) |>
      dplyr::select(type = "type_id", "label")
  }
  omopgenerics::assertChoice(type, types$type, length = 1, null = TRUE)

  # display title
  title <- titles[[component]]
  cli_tit2(title, type, version)

  # List types before choosing which arguments to inspect.
  if (is.null(type)) {
    purrr::walk2(types$type, types$label, \(type, label) {
      cli::cli_inform(c("*" = "{.strong {type}}: {label}"))
    })
    hint <- paste0('sapTypeInfo("', component, '", "', types$type[[1]], '")')
    cli::cli_inform(c(i = "Supply a type to see its arguments, e.g. {.code {hint}}."))
    return(invisible(types))
  }
  parameters <- typeParameterInfo(component, version) |>
    dplyr::filter(.data$type_id == .env$type) |>
    dplyr::select("argument", "type", "default", "description")

  # Show where to use the type, followed by its arguments and input guidance.
  quotedType <- encodeString(type, quote = '"')
  usage <- switch(component,
    cohort = paste0(
      "createSapCohort(cohortName, cohortType = ", quotedType,
      ", inclusions = list(), ...)"
    ),
    cohort_inclusion = paste0(
      "createSapCohortInclusion(inclusionType = ", quotedType, ", ...)"
    ),
    data_source_modification = paste0(
      "createSapDataSourceModification(modificationType = ", quotedType,
      ", dataSourceName = character(), ...)"
    ),
    analysis = paste0(
      "createSapAnalysis(analysisName, analysisType = ", quotedType,
      ", dataSourceName = character(), ...)"
    )
  )
  cli::cli_code(usage)
  if (nrow(parameters) == 0) {
    cli::cli_inform(c(i = "{.emph No additional parameters.}"))
    return(invisible(parameters))
  }
  parameters |>
    purrr::pwalk(\(argument, type, default, description) {
      default <- if (is.na(default)) "-Required-" else paste0("= ", default)
      cli::cli_inform(c(
        "*" = "{.strong {argument}} [{.emph {type}}] {default}",
        " " = "{description}"
      ))
    })

  return(invisible(parameters))
}

cli_tit2 <- function(title, type, version) {
  width <- cli::console_width() - nchar(title) - nchar(version) - 26
  if (!is.null(type)) {
    subtitle <- " = {.strong {type}}"
    width <- width - nchar(type) - 3
  } else {
    subtitle <- ""
  }

  rule <- strrep("\u2500", max(0, width))
  cli::cli_inform(paste0(
    "\u2500\u2500 {.pkg {title}}",
    subtitle,
    " [schema version: {.emph {version}}] \u2500\u2500{rule}"
  ))
}

typeParameterInfo <- function(component, version) {
  if (identical(component, "data_source_modification")) {
    return(purrr::imap_dfr(dataSourceModificationDefinitions, \(definition, typeId) {
      purrr::map_dfr(definition$fields, \(field) {
        dplyr::tibble(
          type_id = typeId,
          argument = field$function_argument,
          type = field$input$type,
          default = NA_character_,
          description = field$description
        )
      })
    }))
  }
  schemaComponent <- if (component == "cohort") "base_cohort" else component
  fields <- sapSchema[[version]][[paste0("omop_sap_", schemaComponent)]] |>
    dplyr::as_tibble()

  if (!"default" %in% names(fields)) {
    fields <- fields |>
      dplyr::mutate(default = NA_character_)
  }
  fields <- fields |>
    dplyr::filter(!is.na(.data$type_id)) |>
    dplyr::mutate(argument = gsub("_([a-z])", "\\U\\1", .data$argument, perl = TRUE)) |>
    dplyr::select("type_id", "argument", "type", "default", "description")

  return(fields)
}
