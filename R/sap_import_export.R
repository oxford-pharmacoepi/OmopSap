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

#' Export a SAP
#'
#' @param path Directory in which to save the file. Missing directories are
#'   created, including parent directories.
#' @param type Export format: `"json"`, `"html"`, `"docx"`, or `"md"`.
#' @inheritParams sapDoc
#'
#' @details
#' JSON preserves the structured SAP for [importSap()]. The other formats are
#' readable documents. Markdown export requires knitr; HTML and Word export
#' require rmarkdown, knitr, and Pandoc.
#'
#' @return The file path, invisibly. The file is named
#'   `sap_<study_id>_<version>.<type>`, with dots in the version replaced by dashes.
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
                      type = "json",
                      validation = "none") {
  # input validation
  omopgenerics::assertChoice(type, c("json", "html", "docx", "md"), length = 1)
  sap <- validateSap(sap, validation = validation)
  path <- validateDirectory(path)

  # path
  file <- file.path(path, paste0(sapFileName(sap), ".", type))

  if (type == "json") {
    json <- sapToJson(sap) |>
      enc2utf8()
    writeLines(json, con = file, useBytes = TRUE)
  } else {
    exportSapDocument(sap, file, type)
  }

  invisible(file)
}

exportSapDocument <- function(sap, file, type) {
  rlang::check_installed("knitr", reason = "to export documents.")
  if (type != "md") {
    rlang::check_installed("rmarkdown", reason = paste0("to export ", type, " documents."))
    if (!ensurePandoc(quiet = TRUE)) {
      cli::cli_abort("Pandoc is required to export {.val {type}}. Install Pandoc or RStudio.")
    }
  }

  templateDir <- system.file("templates", package = "OmopSap")
  if (!nzchar(templateDir)) {
    cli::cli_abort("The SAP document templates are not installed with OmopSap.")
  }
  directory <- tempfile("sap-document-")
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE), add = TRUE)
  template <- file.path(directory, "sap_preview.Rmd")
  if (!file.copy(file.path(templateDir, "sap_preview.Rmd"), template)) {
    cli::cli_abort("Could not copy the SAP document template.")
  }

  if (type == "md") {
    # Remove R Markdown metadata while keeping the rendered document title.
    lines <- readLines(template, encoding = "UTF-8", warn = FALSE)
    metadataEnd <- which(lines == "---")[[2]]
    lines <- c("# Statistical Analysis Plan", "", lines[-seq_len(metadataEnd)])
    environment <- new.env(parent = globalenv())
    environment$params <- list(sap = sap)
    knitr::knit(text = lines, output = file, envir = environment, quiet = TRUE)
  } else {
    outputFormat <- if (type == "html") {
      rmarkdown::html_document(toc = TRUE, toc_float = TRUE, self_contained = TRUE)
    } else {
      rmarkdown::word_document(reference_docx = file.path(templateDir, "reference.docx"))
    }
    rmarkdown::render(
      input = template,
      output_format = outputFormat,
      output_file = basename(file),
      output_dir = normalizePath(dirname(file)),
      intermediates_dir = directory,
      params = list(sap = sap),
      envir = new.env(parent = globalenv()),
      quiet = TRUE
    )
  }
  invisible(file)
}

sapFileName <- function(sap) {
  # Keep study identifiers from introducing path separators into the file name.
  id <- gsub("[^[:alnum:]_.-]", "_", sap$study$study_id)
  paste0("sap_", id, "_", gsub(".", "-", sap$study$version, fixed = TRUE))
}

# export to json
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

# export to docx

# export to html

# import from json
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
