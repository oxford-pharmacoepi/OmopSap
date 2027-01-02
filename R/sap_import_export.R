#' Import a SAP from a JSON file
#'
#' @param file Path to a JSON file written by [exportSap()].
#' @inheritParams sapDoc
#'
#' @details
#' Exporting and importing a constructed SAP preserves its component classes,
#' values, integer and double storage, missing values, and the order of steps.
#' Dates use `YYYY-MM-DD`; invalid or ambiguous date text is rejected instead
#' of becoming a missing value. The `generated_at` timestamp remains a string
#' with its original timezone offset (`YYYY-MM-DDTHH:MM:SS+0000`).
#'
#' @return An `omop_sap` object. Its components are reconstructed and validated
#'   using the schema version stored in the file.
#' @export
#'
#' @examples
#' library(OmopSap)
#' library(omopgenerics)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS00000000"),
#'   codelists = newCodelist(list(acetaminophen = c(1125315L, 1127078L)))
#' )
#'
#' file <- exportSap(sap, path = tempdir())
#' file.exists(file)
#'
#' importedSap <- importSap(file)
#' importedSap
#'
importSap <- function(file, validation = "message") {
  omopgenerics::assertCharacter(file, length = 1, minNumCharacter = 1)
  if (!file.exists(file) || dir.exists(file)) {
    cli::cli_abort("File does not exist or is not a regular file: {.path {file}}.")
  }

  # read file
  txt <- readLines(file, encoding = "UTF-8", warn = FALSE) |>
    paste(collapse = "\n")

  # format as list
  sap <- sapFromJson(txt)

  # validate sap
  sap <- newSap(sap, sapSchemaVersion = sap$sap_schema_version, validation = validation)

  return(sap)
}

#' Export a SAP to a JSON file
#'
#' @param path Directory in which to save the file. Missing directories are
#'   created, including parent directories.
#' @inheritParams sapDoc
#'
#' @return The file path, invisibly. The file is named
#'   `sap_<study_id>_<version>.json`, with dots in the version replaced by dashes.
#'   Characters in the study ID other than letters, numbers, `_`, `.`, and `-`
#'   are replaced by underscores.
#'   An existing file with the same name is replaced.
#'
#' @export
#'
#' @examples
#' library(OmopSap)
#' library(omopgenerics)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS00000000"),
#'   codelists = newCodelist(list(acetaminophen = c(1125315L, 1127078L)))
#' )
#'
#' file <- exportSap(sap, path = tempdir())
#' file.exists(file)
#'
#' importedSap <- importSap(file)
#' importedSap
#'
exportSap <- function(sap,
                      path = getwd(),
                      validation = "none") {
  # input validation
  sap <- validateSap(sap, validation = validation)
  path <- validateDirectory(path)

  # path
  file <- file.path(path, paste0(sapFileName(sap), ".json"))

  # create json format
  json <- sapToJson(sap)

  # encode to utf8
  json <- enc2utf8(json)

  # write file
  writeLines(json, con = file, useBytes = TRUE)

  invisible(file)
}

sapFileName <- function(sap) {
  # Keep study identifiers from introducing path separators into the file name.
  id <- gsub("[^[:alnum:]_.-]", "_", sap$study$study_id)
  paste0("sap_", id, "_", gsub(".", "-", sap$study$version, fixed = TRUE))
}

sapToJson <- function(sap) {
  # unclass sap to bypass further validation
  sap <- unclass(sap)

  # prepare study
  sap$study <- exportStudy(sap$study)

  # prepare data_sources
  sap$data_sources <- exportDataSources(sap$data_sources)

  # prepare codelists
  sap$codelists <- exportCodelists(sap$codelists)

  # prepare cohorts
  sap$cohorts <- exportCohorts(sap$cohorts, version = sap$sap_schema_version)

  # prepare analyses
  sap$analyses <- exportAnalyses(sap$analyses, version = sap$sap_schema_version)

  # prepare data source modifications
  sap$data_source_modifications <- exportDataSourceModifications(
    sap$data_source_modifications, version = sap$sap_schema_version
  )

  # format to JSON format
  jsonlite::toJSON(
    x = sap,
    auto_unbox = TRUE,
    pretty = TRUE,
    na = "null",
    null = "null",
    digits = 17,
    always_decimal = TRUE
  )
}
exportStudy <- function(study) {
  study <- unclass(study)
  study$authors <- I(study$authors)
  return(study)
}
exportDataSources <- function(dataSources) {
  dataSources <- unclass(dataSources)
  if (length(dataSources) == 0) {
    dataSources <- rlang::set_names(list(), character())
  }
  return(dataSources)
}
exportCodelists <- function(codelists) {
  codelists <- unclass(codelists) |>
    purrr::map(\(entry) {
      entry$content <- encodeCodelistTable(entry$content)
      return(entry)
    })
  if (length(codelists) == 0) {
    codelists <- rlang::set_names(list(), character())
  }
  return(codelists)
}
exportCohorts <- function(cohorts, version) {
  cohorts <- unclass(cohorts) |>
    purrr::map(\(cohort) {
      cohort$base_cohort <- exportSapParameters(
        cohort$base_cohort, "base_cohort", cohort$base_cohort$cohort_type, version
      )
      cohort$inclusions <- unclass(cohort$inclusions) |>
        purrr::map(\(inclusion) {
          exportSapParameters(inclusion, "cohort_inclusion", inclusion$inclusion_type, version)
        })
      return(cohort)
    })
  if (length(cohorts) == 0) {
    cohorts <- rlang::set_names(list(), character())
  }
  return(cohorts)
}
exportAnalyses <- function(analyses, version) {
  analyses <- unclass(analyses) |>
    purrr::map(\(analysis) {
      exportSapParameters(analysis, "analysis", analysis$analysis_type, version)
    })
  if (length(analyses) == 0) {
    analyses <- rlang::set_names(list(), character())
  }
  return(analyses)
}
exportSapParameters <- function(x, component, typeId, version) {
  x <- unclass(x)
  if (component %in% c(
    "analysis", "data_source_modification", "base_cohort", "cohort_inclusion"
  )) {
    fields <- componentFields(component, typeId)
    x[purrr::map_chr(fields, "json_argument")] <- purrr::map(fields, \(field) {
      value <- x[[field$json_argument]]
      if (is.null(value)) {
        return(NULL)
      }
      if (identical(field$input$type, "date")) {
        value <- format(value, "%Y-%m-%d")
        if (identical(field$input$length, 2L)) {
          return(I(value))
        }
        return(value)
      }
      if (identical(field$input$type, "numeric") && any(is.infinite(value))) {
        return(as.character(value))
      }
      if (identical(field$input$type, "age_group")) {
        return(purrr::map(value, exportCohortInterval))
      }
      if (identical(field$input$type, "strata")) {
        return(purrr::map(value, I))
      }
      if (identical(field$input$type, "source_name") ||
          identical(field$input$type, "cohort_name") ||
          identical(field$input$type, "codelist_name") ||
          identical(field$input$type, "cohort_names") ||
          identical(field$input$type, "concept_id") ||
          (identical(field$input$type, "choice") && !identical(field$input$length, 1L))) {
        return(I(value))
      }
      return(value)
    })
    return(x)
  }
  fields <- componentValidationSchema(component, typeId = typeId, version = version) |>
    dplyr::filter(.data$argument %in% names(.env$x))
  parameters <- purrr::map2(fields$argument, fields$type, \(name, type) {
    value <- x[[name]]
    if (is.null(value)) {
      return(NULL)
    }
    switch(type,
      date = format(value, "%Y-%m-%d"),
      date_range = I(format(value, "%Y-%m-%d")),
      interval = exportCohortInterval(value),
      intervals = purrr::map(value, exportCohortInterval),
      sex = I(value),
      source_names = I(value),
      cohort_names = I(value),
      omop_tables = I(value),
      omop_type_concept_ids = I(value),
      strata = purrr::map(value, I),
      integer = if (is.infinite(value)) as.character(value) else value,
      positive_integer = if (is.infinite(value)) as.character(value) else value,
      value
    )
  }) |>
    rlang::set_names(fields$argument)
  x[names(parameters)] <- parameters

  return(x)
}
exportCohortInterval <- function(x) {
  purrr::map(x, \(value) {
    if (is.infinite(value)) {
      value <- as.character(value)
    }
    return(value)
  })
}
exportDataSourceModifications <- function(dataSourceModifications, version) {
  unclass(dataSourceModifications) |>
    purrr::map(\(item) {
      exportSapParameters(item, "data_source_modification", item$data_source_modification_type, version)
    })
}

sapFromJson <- function(json) {
  # read json
  sap <- jsonlite::fromJSON(json, simplifyVector = FALSE)

  # prepare components
  sap$study <- importStudy(sap$study)
  sap$codelists <- importCodelists(sap$codelists)
  sap$cohorts <- importCohorts(sap$cohorts, version = sap$sap_schema_version)
  sap$analyses <- importAnalyses(sap$analyses, version = sap$sap_schema_version)
  sap$data_source_modifications <- importDataSourceModifications(
    sap$data_source_modifications, version = sap$sap_schema_version
  )

  return(sap)
}
importStudy <- function(study) {
  study$authors <- importVector(study$authors)
  return(study)
}
importCodelists <- function(codelists) {
  purrr::imap(codelists, \(entry, name) {
    content <- decodeCodelistTable(entry$content)
    content <- rlang::set_names(list(content), name)

    # reconstruct external objects with their own constructors
    switch(
      entry$type,
      codelist = omopgenerics::newCodelist(purrr::map(content, "concept_id")),
      codelist_with_details = omopgenerics::newCodelistWithDetails(content),
      concept_set_expression = omopgenerics::newConceptSetExpression(content)
    )
  })
}
importCohorts <- function(cohorts, version) {
  purrr::map(cohorts, \(cohort) {
    cohort$base_cohort <- importSapParameters(
      cohort$base_cohort, "base_cohort", cohort$base_cohort$cohort_type, version
    )
    cohort$inclusions <- purrr::map(cohort$inclusions, \(inclusion) {
      importSapParameters(inclusion, "cohort_inclusion", inclusion$inclusion_type, version)
    })
    return(cohort)
  })
}
importAnalyses <- function(analyses, version) {
  purrr::map(analyses, \(analysis) {
    importSapParameters(analysis, "analysis", analysis$analysis_type, version)
  })
}
importSapParameters <- function(x, component, typeId, version) {
  if (component %in% c(
    "analysis", "data_source_modification", "base_cohort", "cohort_inclusion"
  )) {
    fields <- componentFields(component, typeId)
    parameterNames <- purrr::map_chr(fields, "json_argument")
    x[parameterNames] <- purrr::map(fields, \(field) {
      value <- x[[field$json_argument]]
      if (is.null(value)) {
        return(NULL)
      }
      if (identical(field$input$type, "date")) {
        return(as.character(importVector(value)))
      }
      if (identical(field$input$type, "numeric")) {
        return(importNumeric(value))
      }
      if (identical(field$input$type, "age_group")) {
        return(purrr::map(value, importNumeric))
      }
      if (identical(field$input$type, "strata")) {
        return(purrr::map(value, importVector))
      }
      if (identical(field$input$type, "cohort_name")) {
        return(importVector(value))
      }
      return(importVector(value))
    })
    return(x)
  }
  fields <- componentValidationSchema(component, typeId = typeId, version = version) |>
    dplyr::filter(.data$argument %in% names(.env$x))
  parameters <- purrr::map2(fields$argument, fields$type, \(name, type) {
    value <- x[[name]]
    if (is.null(value)) {
      return(NULL)
    }
    switch(type,
      date_range = as.character(importVector(value)),
      interval = importNumeric(value),
      intervals = purrr::map(value, importNumeric),
      sex = importVector(value),
      source_names = importVector(value),
      cohort_names = importVector(value),
      omop_tables = importVector(value),
      omop_type_concept_ids = importVector(value),
      strata = purrr::map(value, importVector),
      integer = importNumeric(value),
      positive_integer = importNumeric(value),
      value
    )
  }) |>
    rlang::set_names(fields$argument)
  x[names(parameters)] <- parameters

  return(x)
}
importDataSourceModifications <- function(dataSourceModifications, version) {
  purrr::map(dataSourceModifications, \(item) {
    importSapParameters(item, "data_source_modification", item$data_source_modification_type, version)
  })
}
importVector <- function(x) {
  # keep missing positions, such as an open date range boundary
  x <- purrr::map(x, \(value) {
    if (is.null(value)) {
      value <- NA
    }
    return(value)
  }) |>
    unlist(use.names = FALSE)

  if (is.null(x)) {
    x <- character()
  }
  return(x)
}

importNumeric <- function(x) {
  purrr::map(x, \(value) {
    if (is.character(value) && value %in% c("Inf", "-Inf")) {
      value <- as.numeric(value)
    }
    return(value)
  }) |>
    importVector()
}

encodeCodelistTable <- function(table) {
  # retain column names even when there are no rows
  return(list(columns = I(names(table)), rows = table))
}
decodeCodelistTable <- function(table) {
  columnNames <- importVector(table$columns)
  columns <- columnNames |>
    rlang::set_names() |>
    purrr::map(\(name) {
      purrr::map(table$rows, name) |>
        importVector()
    })

  table <- dplyr::as_tibble(columns) |>
    castCodelistColumns()

  return(table)
}
