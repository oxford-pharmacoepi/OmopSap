# This should be an independent package at some point:
# https://github.com/oxford-pharmacoepi/DataSourceDescriptions

#' Create a Data Source Description
#'
#' This is a low level constructor, please use [createSapDataSource()] for a
#' user friendly `omop_sap_data_source` constructor.
#'
#' @param x A description of a data source, a list of descriptions, or an
#'   existing `omop_sap_data_source` collection. Each description contains
#'   `administrative_details`, `data_collection`, and `omop_standardisation`
#'   lists. The name and acronym are required; omitted optional fields are
#'   stored as `NA_character_`. Input list names are ignored: the collection is
#'   named and sorted by the validated data source acronyms, which must be unique.
#' @inheritParams sapSchemaVersionDoc
#'
#' @return An object of class `omop_sap_data_source`.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' source <- newSapDataSource(list(
#'   administrative_details = list(
#'     data_source_name = "Example data source",
#'     data_source_acronym = "EDS"
#'   ),
#'   data_collection = list(
#'     geography = "United Kingdom",
#'     population = "Adults registered in participating practices",
#'     healthcare_setting_type_of_data = "Electronic health records",
#'     data_collection_process = "Data are captured during routine care.",
#'     general_representativeness = "Representative of participating practices.",
#'     data_source_coding = "Clinical events are recorded using source codes.",
#'     source_quality_control = "Source data are checked before release.",
#'     linkage = "No external linkage is included.",
#'     mortality = "Deaths are captured from primary care records.",
#'     source_limitations = "Information recorded outside participating practices may be incomplete."
#'   ),
#'   omop_standardisation = list(
#'     omop_mapping = "Source data are mapped to the OMOP CDM.",
#'     omop_quality_control = "Mapped data are checked using OMOP quality checks."
#'   )
#' ))
#' source
#'
#' sources <- newSapDataSource(list(
#'   list(
#'     administrative_details = list(
#'       data_source_name = "Test 1",
#'       data_source_acronym = "T1"
#'     ),
#'     data_collection = list(),
#'     omop_standardisation = list()
#'   ),
#'   list(
#'     administrative_details = list(
#'       data_source_name = "Test 2",
#'       data_source_acronym = "T2"
#'     ),
#'     data_collection = list(),
#'     omop_standardisation = list()
#'   )
#' ))
#' sources
#'
newSapDataSource <- function(x, sapSchemaVersion = currentSapSchemaVersion()) {
  # input validation
  sapSchemaVersion <- validateSapSchemaVersion(sapSchemaVersion)
  omopgenerics::assertList(x)

  # collect data source descriptions
  if (inherits(x, "omop_sap_data_source")) {
    x <- unclass(x)
  } else {
    sections <- names(dataSourceDefinition$sections)
    containsDescriptions <- length(x) > 0 &&
      purrr::every(x, \(value) is.list(value) && all(sections %in% names(value)))
    if (!containsDescriptions && any(sections %in% names(x))) {
      x <- list(x)
    }
  }

  x <- validateDataSourceDescription(x)

  return(x)
}

#' Create a SAP data source from descriptive fields
#'
#' @param dataSourceName Full name of the data source. Required, non-empty
#'   single character string.
#' @param dataSourceAcronym Acronym identifying the data source. Required,
#'   non-empty single character string. Acronyms must be unique when combining sources.
#' @param dataSourceWebsite URL of the data source's website.
#' @param hmaEmaCatalogue URL of the data source's entry in the HMA-EMA
#'   Catalogues of real-world data sources and studies.
#' @param mainReferences Bibliographic references describing the data source.
#' @param geography Geographic coverage of the data source.
#' @param population Description of the population covered by the data source.
#' @param healthcareSettingTypeOfData Healthcare settings and types of data
#'   recorded, such as primary care electronic health records.
#' @param dataCollectionProcess How the source data are collected and processed.
#' @param generalRepresentativeness Representativeness of the source population
#'   relative to the population of interest.
#' @param dataSourceCoding Coding systems used in the source data before OMOP
#'   standardisation.
#' @param sourceQualityControl Quality checks applied to the source data before
#'   OMOP standardisation.
#' @param linkage Available linkages to other data sources and any restrictions.
#' @param mortality How deaths are captured and validated in the source data.
#' @param sourceLimitations Known limitations of the source data and coverage.
#' @param omopQualityControl Quality checks applied after mapping to the OMOP
#'   Common Data Model (CDM).
#' @param omopMapping Description of the mapping to the OMOP CDM and standard
#'   vocabularies, including relevant versions and mapping decisions.
#'
#' @details
#' The name, acronym, and website URLs must be single character strings.
#' Other descriptive fields accept character vectors, collapsed into a single
#' string separated by newlines by [newSapDataSource()]. Optional arguments
#' default to `NULL` and are stored as `NA_character_`; they may also be supplied
#' as `NA_character_`.
#'
#' @return An object of class `omop_sap_data_source` containing one description,
#'   named by `dataSourceAcronym`. It can be passed to [createSap()] as
#'   `dataSources` or combined with other sources using [c()].
#' @seealso [newSapDataSource()] for constructing a collection from lists.
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' source1 <- createSapDataSource(
#'   dataSourceName = "Example data source",
#'   dataSourceAcronym = "EDS",
#'   geography = "United Kingdom",
#'   healthcareSettingTypeOfData = "Primary care electronic health records",
#'   sourceLimitations = "Care outside participating practices may be incomplete.",
#'   omopMapping = "Mapped to OMOP CDM v5.4 and standard vocabularies."
#' )
#' source1
#'
#' source2 <- createSapDataSource(
#'   dataSourceName = "Example data source 2",
#'   dataSourceAcronym = "EDS2"
#' )
#' source2
#'
#' sources <- c(source1, source2)
#' sources
#'
#' sap <- createSap(
#'   study = createSapStudy(studyId = "EUPAS1000000000"),
#'   dataSources = sources
#' )
#' sap
#'
createSapDataSource <- function(dataSourceName,
                                dataSourceAcronym,
                                dataSourceWebsite = NULL,
                                hmaEmaCatalogue = NULL,
                                mainReferences = NULL,
                                geography = NULL,
                                population = NULL,
                                healthcareSettingTypeOfData = NULL,
                                dataCollectionProcess = NULL,
                                generalRepresentativeness = NULL,
                                dataSourceCoding = NULL,
                                sourceQualityControl = NULL,
                                linkage = NULL,
                                mortality = NULL,
                                sourceLimitations = NULL,
                                omopQualityControl = NULL,
                                omopMapping = NULL) {
  # construct and validate data source description
  list(
    administrative_details = list(
      data_source_name = dataSourceName,
      data_source_acronym = dataSourceAcronym,
      data_source_website = dataSourceWebsite,
      hma_ema_catalogue = hmaEmaCatalogue,
      main_references = mainReferences
    ),
    data_collection = list(
      geography = geography,
      population = population,
      healthcare_setting_type_of_data = healthcareSettingTypeOfData,
      data_collection_process = dataCollectionProcess,
      general_representativeness = generalRepresentativeness,
      data_source_coding = dataSourceCoding,
      source_quality_control = sourceQualityControl,
      linkage = linkage,
      mortality = mortality,
      source_limitations = sourceLimitations
    ),
    omop_standardisation = list(
      omop_mapping = omopMapping,
      omop_quality_control = omopQualityControl
    )
  ) |>
    newSapDataSource()
}

#' Update a field in a SAP data source
#'
#' @param dataSourceName Acronym of the existing data source to update, as
#'   listed in `names(sap$data_sources)`.
#' @param dataSourceField Field to update, using its camelCase name:
#'   `dataSourceName`, `dataSourceAcronym`, `dataSourceWebsite`,
#'   `hmaEmaCatalogue`, `mainReferences`, `geography`, `population`,
#'   `healthcareSettingTypeOfData`, `dataCollectionProcess`,
#'   `generalRepresentativeness`, `dataSourceCoding`, `sourceQualityControl`,
#'   `linkage`, `mortality`, `sourceLimitations`, `omopMapping`, or
#'   `omopQualityControl`.
#' @param dataSourceValue New value, validated by [newSapDataSource()].
#'   Character vectors in descriptive text fields are joined with newlines;
#'   the name, acronym, and website URLs must be single strings. Optional fields can be cleared
#'   with `NULL` or `NA_character_`; the name and acronym must remain non-empty
#'   and non-missing.
#' @inheritParams sapDoc
#'
#' @details
#' Updating `dataSourceAcronym` also renames the entry in `sap$data_sources`.
#' The collection is sorted by acronym, and duplicate acronyms are rejected.
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [createSapDataSource()], [appendDataSource()], [removeDataSource()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   dataSources = createSapDataSource("Example data source", "EDS")
#' )
#' sap
#'
#' # change geography field
#' sap <- sap |>
#'   updateDataSource("EDS", "geography", "England and Wales")
#' sap
#' sap$data_sources$EDS$data_collection$geography
#'
#' # change the acronym of a data source
#' sap <- sap |>
#'   updateDataSource("EDS", "dataSourceAcronym", "NEW")
#' sap
#'
updateDataSource <- function(sap,
                             dataSourceName,
                             dataSourceField,
                             dataSourceValue,
                             validation = "none") {
  # input validation
  sap <- validateSapArgument(sap)
  omopgenerics::assertChoice(dataSourceName, names(sap$data_sources), length = 1)
  fieldNames <- dataSourceDefinition$section |>
    purrr::map(\(sec) purrr::map_chr(sec$fields, "function_argument")) |>
    purrr::flatten_chr()
  omopgenerics::assertChoice(dataSourceField, fieldNames, length = 1)

  # find the data source and update it
  loc <- dataSourceLocation(dataSourceField)
  sources <- unclass(sap$data_sources)
  sources[[dataSourceName]][[loc$section]][loc$json_argument] <- list(dataSourceValue)

  # validate the collection and update acronym names
  sap$data_sources <- newSapDataSource(sources)

  sap <- validateSap(sap, validation = validation)
  return(sap)
}

dataSourceLocation <- function(field) {
  for (nm in names(dataSourceDefinition$section)) {
    fields <- dataSourceDefinition$sections[[nm]]$fields |>
      purrr::keep(\(x) identical(x$function_argument, field))
    if (length(fields) == 1) {
      return(list(section = nm, json_argument = fields[[1]]$json_argument))
    }
  }
}

#' Append data sources to a SAP
#'
#' @inheritParams sapComponentsDoc
#' @inheritParams sapDoc
#'
#' @details
#' Existing and appended sources are validated and sorted by acronym.
#' Duplicate acronyms, including duplicates of existing sources, are rejected.
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [updateDataSource()], [removeDataSource()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(study = createSapStudy("EUPAS1000000000"))
#' sap
#'
#' sap <- sap |>
#'   appendDataSource(createSapDataSource("Example data source", "EDS"))
#' sap
#'
#' sap <- sap |>
#'   appendDataSource(c(
#'     createSapDataSource("Another data source", "ADS"),
#'     createSapDataSource("Third data source", "TDS")
#'   ))
#' sap
#'
appendDataSource <- function(sap,
                             dataSources,
                             validation = "none") {
  # input validation
  sap <- validateSapArgument(sap)
  if (!inherits(dataSources, "omop_sap_data_source")) {
    cli::cli_abort(c(
      x = "You can only assign to <data_sources> a valid {.cls omop_sap_data_source}.",
      i = "Please use `createSapDataSource()` to create a data source description object."
    ))
  }

  # combine and validate data sources
  sap$data_sources <- c(sap$data_sources, dataSources)

  sap <- validateSap(sap, validation = validation)
  return(sap)
}

#' Remove data sources from a SAP
#'
#' @param dataSourceName Non-empty character vector of data source acronyms to
#'   remove, as listed in `names(sap$data_sources)`.
#' @inheritParams sapDoc
#'
#' @details
#' Unknown acronyms produce an informational message and are skipped. Removing
#' all sources leaves an empty `omop_sap_data_source` collection.
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [appendDataSource()], [updateDataSource()]
#' @export
#'
#' @examples
#' library(OmopSap)
#'
#' sap <- createSap(
#'   study = createSapStudy("EUPAS1000000000"),
#'   dataSources = c(
#'     createSapDataSource("Example data source", "EDS"),
#'     createSapDataSource("Another data source", "ADS")
#'   )
#' )
#' sap
#'
#' sap <- sap |>
#'   removeDataSource("EDS")
#' sap
#'
removeDataSource <- function(sap,
                             dataSourceName,
                             validation = "none") {
  # input validation
  sap <- validateSapArgument(sap)
  omopgenerics::assertCharacter(dataSourceName, minNumCharacter = 1)
  if (length(dataSourceName) == 0) {
    cli::cli_abort(c(x = "{.arg dataSourceName} must contain at least one acronym."))
  }

  # remove data sources
  for (sourceName in dataSourceName) {
    if (!sourceName %in% names(sap$data_sources)) {
      cli::cli_inform(c("!" = "{.var {sourceName}} does not exist in sap."))
    } else {
      sap$data_sources[[sourceName]] <- NULL
    }
  }
  sap$data_sources <- newSapDataSource(sap$data_sources)
  sap <- validateSap(sap, validation = validation)
  return(sap)
}

validateDataSourceDescription <- function(x,
                                          call = parent.frame()) {
  if (length(x) == 0) {
    return(structure(.Data = list(), class = c("omop_sap_data_source", "list")))
  }

  x <- x |>
    purrr::imap(\(description, id) {
      validateSingleDataSourceDescription(description, id, call = call)
    })

  sourceNames <- x |>
    purrr::map_chr(\(description) {
      description$administrative_details$data_source_acronym
    })

  if (length(sourceNames) != length(unique(sourceNames))) {
    cli::cli_abort(c(x = "Data source acronyms must be unique."), call = call)
  }

  x <- x |>
    rlang::set_names(sourceNames)
  x <- x[order(names(x))]

  # create sap data source
  x <- structure(
    .Data = x,
    class = c("omop_sap_data_source", "list")
  )

  return(x)
}

validateSingleDataSourceDescription <- function(description,
                                                nm,
                                                call = parent.frame()) {
  if (!is.list(description)) {
    cli::cli_abort(c(x = "Data source description {.pkg {nm}} is not a list."), call = call)
  }

  nm <- as.character(nm)
  definition <- dataSourceDefinition
  sectionNames <- names(definition$sections)
  omopgenerics::assertList(description, na = TRUE, call = call)
  hasInvalidNames <- length(description) > 0 && (
    is.null(names(description)) || anyNA(names(description)) || any(!nzchar(names(description)))
  )
  if (hasInvalidNames) {
    cli::cli_abort("{.arg description} must be a named list with non-empty names.", call = call)
  }
  present <- names(description)
  duplicates <- unique(present[duplicated(present)])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated sections in {.cls omop_sap_data_source}: {duplicates}.", call = call)
  }
  missing <- setdiff(sectionNames, present)
  if (length(missing) > 0) {
    cli::cli_abort("Missing section in {.cls omop_sap_data_source}: {missing}.", call = call)
  }
  unexpected <- setdiff(present, sectionNames)
  if (length(unexpected) > 0) {
    cli::cli_abort("Unexpected section in {.cls omop_sap_data_source}: {unexpected}.", call = call)
  }

  description <- purrr::map(sectionNames, \(sectionName) {
    validateDataSourceDescriptionSection(
      nm = nm,
      section = description[[sectionName]],
      sectionName = sectionName,
      call = call,
      definition = definition
    )
  }) |>
    rlang::set_names(sectionNames)

  return(description)
}

validateDataSourceDescriptionSection <- function(nm,
                                                 section,
                                                 sectionName,
                                                 call = parent.frame(),
                                                 definition = dataSourceDefinition) {
  if (!is.list(section)) {
    cli::cli_abort(
      c(x = "Section {.var {sectionName}} of {.pkg {nm}} must be a list."), call = call
    )
  }
  omopgenerics::assertList(section, na = TRUE, call = call)
  hasInvalidNames <- length(section) > 0 && (
    is.null(names(section)) || anyNA(names(section)) || any(!nzchar(names(section)))
  )
  if (hasInvalidNames) {
    cli::cli_abort("{.arg section} must be a named list with non-empty names.", call = call)
  }

  fields <- definition$sections[[sectionName]]$fields
  fieldNames <- purrr::map_chr(fields, "json_argument")
  present <- names(section)
  duplicates <- unique(present[duplicated(present)])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated fields in {.cls omop_sap_data_source}: {duplicates}.", call = call)
  }
  required <- purrr::map_lgl(fields, "required")
  missing <- setdiff(fieldNames[required], present)
  if (length(missing) > 0) {
    cli::cli_abort("Missing field in {.cls omop_sap_data_source}: {missing}.", call = call)
  }
  unexpected <- setdiff(present, fieldNames)
  if (length(unexpected) > 0) {
    cli::cli_abort("Unexpected field in {.cls omop_sap_data_source}: {unexpected}.", call = call)
  }

  values <- purrr::map(fields, \(field) {
    argument <- field$json_argument
    value <- if (argument %in% present) section[[argument]] else NA_character_
    validateField(
      x = value,
      field = argument,
      required = field$required,
      input = field$input,
      call = call
    )
  }) |>
    rlang::set_names(fieldNames)

  return(values)
}

#' @export
print.omop_sap_data_source <- function(x, description = TRUE, ...) {
  cli_title("Data Sources")
  if (length(x) == 0) {
    cli::cli_inform(c("!" = "{.emph No Data Sources included in this study.}"))
  } else {
    x |>
      purrr::walk(\(source) {
        details <- source$administrative_details
        cli::cli_inform(c(
          "*" = "{details$data_source_name} ({.strong {details$data_source_acronym}})"
        ))
      })
  }
  invisible(x)
}

#' @export
`[[<-.omop_sap_data_source` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1, minNumCharacter = 1)
  if (!is.null(value)) {
    value <- newSapDataSource(value)
    if (length(value) != 1) {
      cli::cli_abort(c(x = "Only one data source can be assigned at a time."))
    }
    if (i != names(value)) {
      cli::cli_abort(c(x = "Data source named {names(value)} cannot be assigned to {i}."))
    }
    value <- value[[1]]
  }
  updated <- NextMethod()
  sources <- unclass(updated)
  structure(sources[order(names(sources))], class = class(updated))
}

#' @export
`$<-.omop_sap_data_source` <- function(x, i, value) {
  x[[i]] <- value
  return(x)
}

#' @export
`[<-.omop_sap_data_source` <- function(x, i, value) {
  cli::cli_abort(c(x = "Use `$` or `[[` to edit individual data sources."))
}

#' @export
`c.omop_sap_data_source` <- function(...) {
  unname(list(...)) |>
    purrr::map(\(x) unclass(newSapDataSource(x))) |>
    purrr::list_flatten(name_repair = "minimal") |>
    newSapDataSource()
}
