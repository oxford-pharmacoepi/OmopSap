#' Discover SAP types and their arguments
#'
#' List the available types for a component, or inspect the arguments, defaults,
#' and input descriptions for one type. This uses the same CSV definitions as
#' the component help pages.
#'
#' @param component One of `"cohort"`, `"cohort_inclusion"`, or
#'   `"data_source_modification"`.
#' @param type A type name. With `NULL`, list the available types.
#' @inheritParams sapSchemaVersionDoc
#'
#' @details
#' The argument information describes type-specific parameters supplied through `...`.
#' Common arguments such as `cohortName`, `inclusions`, and `dataSourceName` are
#' documented in the corresponding constructor. A default shown as `Required`
#' means the argument must be supplied. Omitted arguments with defaults receive
#' those values when the component is constructed.
#'
#' @return Invisibly, a data frame with `type` and `label` when `type = NULL`,
#'   or `argument`, `type`, `default`, and `description` for a selected type.
#'   In the returned argument table, `NA` in `default` means required.
#' @seealso [createSapCohort()], [createCohortInclusion()],
#'   [createSapDataSourceModification()]
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' sapTypeInfo("cohort")
#' sapTypeInfo("cohort", "concept")
#' sapTypeInfo("cohort_inclusion", "require_age")
#' sapTypeInfo("data_source_modification", "filter_type")
#'
sapTypeInfo <- function(component,
                        type = NULL,
                        sapSchemaVersion = currentSapSchemaVersion()) {
  version <- validateSapSchemaVersion(sapSchemaVersion)
  titles <- c(
    cohort = "Cohort Types", cohort_inclusion = "Cohort Inclusion Types",
    data_source_modification = "Data Source Modification Types"
  )
  omopgenerics::assertChoice(component, names(titles), length = 1)
  types <- sapTypes[[version]]
  types <- types[types$object == component, c("type_id", "label")]
  names(types)[1] <- "type"
  rownames(types) <- NULL
  if (!is.null(type)) omopgenerics::assertChoice(type, types$type, length = 1)

  # display title
  title <- titles[[component]]
  cli_tit2(title, type, version)

  # List types before choosing which arguments to inspect.
  if (is.null(type)) {
    purrr::walk2(types$type, types$label, function(type, label) {
      cli::cli_inform(c("*" = "{.strong {type}}: {label}"))
    })
    hint <- paste0('sapTypeInfo("', component, '", "', types$type[[1]], '")')
    cli::cli_inform(c(i = "Supply a type to see its arguments, e.g. {.code {hint}}."))
    return(invisible(types))
  }
  parameters <- typeParameterInfo(component, version)
  parameters <- parameters[parameters$type_id == type, c("argument", "type", "default", "description")]
  rownames(parameters) <- NULL

  # Show where to use the type, followed by its arguments and input guidance.
  quotedType <- encodeString(type, quote = '"')
  usage <- switch(component,
    cohort = paste0("createSapCohort(cohortName, cohortType = ", quotedType, ", inclusions = list(), ...)"),
    cohort_inclusion = paste0("createCohortInclusion(inclusionType = ", quotedType, ", ...)"),
    data_source_modification = paste0(
      "createSapDataSourceModification(modificationType = ", quotedType, ", dataSourceName = character(), ...)"
    )
  )
  cli::cli_code(usage)
  if (!nrow(parameters)) {
    cli::cli_inform(c(i = "{.emph No additional parameters.}"))
    return(invisible(parameters))
  }
  display <- parameters
  display$default[is.na(display$default)] <- "-Required-"
  print(display, row.names = FALSE, right = FALSE)

  return(invisible(parameters))
}

cli_tit2 <- function(title, type, version) {
  width <- max(0, cli::console_width() - nchar(title) - nchar(version) - 26)
  if (!is.null(type)) {
    subtitle <- " = {.strong {type}}"
    width <- width - nchar(type) - 3
  } else {
    subtitle <- ""
  }

  rule <- strrep("─", width)
  cli::cli_inform(paste0(
    "── {.pkg {title}}",
    subtitle,
    " [schema version: {.emph {version}}] ──{rule}"
  ))
}

typeParameterInfo <- function(component, version) {
  schemaComponent <- if (component == "cohort") "base_cohort" else component
  fields <- sapSchema[[version]][[paste0("omop_sap_", schemaComponent)]]

  # Modifications use their existing parameter CSV layout.
  if (component == "data_source_modification") {
    fields <- data.frame(
      type_id = fields$type, argument = fields$parameter,
      type = fields$value, description = fields$description
    )
  }
  fields <- fields[!is.na(fields$type_id), , drop = FALSE]
  if (!"default" %in% names(fields)) fields$default <- NA_character_
  fields$argument <- gsub("_([a-z])", "\\U\\1", fields$argument, perl = TRUE)

  return(fields[c("type_id", "argument", "type", "default", "description")])
}
