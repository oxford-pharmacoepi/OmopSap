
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
#'
#' @return An object of class `omop_sap_data_source`.
#' @export
#'
#' @examples
#' library(shinySAP)
#'
#' newSapDataSource(list(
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
#'
#' newSapDataSource(list(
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
#'
newSapDataSource <- function(x) {
  omopgenerics::assertList(x)
  if (inherits(x, "omop_sap_data_source")) {
    x <- unclass(x)
  } else {
    sections <- unique(componentValidationSchema("omop_sap_data_source")$section)
    containsDescriptions <- length(x) > 0 && all(vapply(x, function(value) {
      is.list(value) && all(sections %in% names(value))
    }, logical(1)))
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
#' library(shinySAP)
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
#'   study = createStudySap(studyId = "EUPAS1000000000"),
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
  # Delegate validation and normalisation to the list constructor.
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
#' @param sap An `omop_sap` object.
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
#' library(shinySAP)
#'
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   dataSources = createSapDataSource("Example data source", "EDS")
#' )
#' sap
#'
#' # change geography field
#' sap <- updateDataSource(sap, "EDS", "geography", c("England and Wales"))
#' sap$data_sources$EDS$data_collection$geography
#'
#' # change name of a data source
#' sap <- updateDataSource(sap, "EDS", "dataSourceAcronym", "NEW")
#'
#' sap
#'
updateDataSource <- function(sap,
                             dataSourceName,
                             dataSourceField,
                             dataSourceValue) {
  # input check
  sap <- validateSapArgument(sap)
  omopgenerics::assertChoice(dataSourceName, names(sap$data_sources), length = 1)
  fields <- componentValidationSchema("omop_sap_data_source")
  fieldNames <- gsub("_([a-z])", "\\U\\1", fields$argument, perl = TRUE)
  omopgenerics::assertChoice(dataSourceField, fieldNames, length = 1)

  # find the data source and update it
  field <- fields[match(dataSourceField, fieldNames), , drop = FALSE]
  sources <- unclass(sap$data_sources)
  sources[[dataSourceName]][[field$section]][field$argument] <- list(dataSourceValue)

  # Rebuild the collection so acronym changes are validated and renamed.
  sap$data_sources <- newSapDataSource(sources)

  sap
}

#' Append data sources to a SAP
#'
#' @param sap An `omop_sap` object.
#' @param dataSources An `omop_sap_data_source` collection created with
#'   [createSapDataSource()] or [newSapDataSource()]. It may contain one or more
#'   data sources, or be empty.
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
#' sap <- createSap(study = createStudySap("EUPAS1000000000"))
#' sap <- appendDataSource(sap, createSapDataSource("Example data source", "EDS"))
#' sap <- appendDataSource(sap, c(
#'   createSapDataSource("Another data source", "ADS"),
#'   createSapDataSource("Third data source", "TDS")
#' ))
#' names(sap$data_sources)
#'
appendDataSource <- function(sap,
                             dataSources) {
  # input validation
  sap <- validateSapArgument(sap)
  if (!inherits(dataSources, "omop_sap_data_source")) {
    cli::cli_abort(c(
      x = "You can only assign to <data_sources> a valid {.cls omop_sap_data_source}.",
      i = "Please use `createSapDataSource()` to create a data source description object."
    ))
  }

  # Combine and validate, rejecting duplicate acronyms.
  sap$data_sources <- c(sap$data_sources, dataSources)

  sap
}

#' Remove data sources from a SAP
#'
#' @param sap An `omop_sap` object.
#' @param dataSourceName Non-empty character vector of data source acronyms to
#'   remove, as listed in `names(sap$data_sources)`.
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
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   dataSources = c(
#'     createSapDataSource("Example data source", "EDS"),
#'     createSapDataSource("Another data source", "ADS")
#'   )
#' )
#' sap <- removeDataSource(sap, c("EDS", "ADS"))
#' sap$data_sources
#'
removeDataSource <- function(sap,
                             dataSourceName) {
  sap <- validateSapArgument(sap)
  omopgenerics::assertCharacter(dataSourceName, minNumCharacter = 1)
  if (length(dataSourceName) == 0) {
    cli::cli_abort(c(x = "{.arg dataSourceName} must contain at least one acronym."))
  }

  for (dsn in dataSourceName) {
    if (!dsn %in% names(sap$data_sources)) {
      cli::cli_inform(c("!" = "{.var {dsn}} does not exist in sap."))
    } else {
      sap$data_sources[[dsn]] <- NULL
    }
  }
  sap$data_sources <- newSapDataSource(sap$data_sources)
  sap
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

  nms <- x |>
    purrr::map_chr(\(description) {
      description$administrative_details$data_source_acronym
    })

  if (length(nms) != length(unique(nms))) {
    cli::cli_abort(c(x = "Data source acronyms must be unique."), call = call)
  }

  names(x) <- nms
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

  sections <- unique(componentValidationSchema("omop_sap_data_source", call = call)$section)
  duplicatedSections <- unique(names(description)[duplicated(names(description))])
  if (length(duplicatedSections) > 0) {
    cli::cli_abort(c(x = "Duplicated sections in data source {.pkg {nm}}: {duplicatedSections}."), call = call)
  }
  missingSections <- setdiff(sections, names(description))
  extraSections <- setdiff(names(description), sections)

  if (length(missingSections) > 0) {
    cli::cli_abort(c(x = "Missing section in data source {.pkg {nm}}: {.var {missingSections}}."), call = call)
  }
  if (length(extraSections) > 0) {
    cli::cli_abort(c(x = "Unexpected section in data source {.pkg {nm}}: {.var {extraSections}}."), call = call)
  }

  description <- description[sections]

  for (section in sections) {
    description[[section]] <- validateDataSourceDescriptionSection(
      nm = nm,
      section = description[[section]],
      sectionName = section,
      call = call
    )
  }

  return(description)
}
validateDataSourceDescriptionSection <- function(nm,
                                                 section,
                                                 sectionName,
                                                 call = parent.frame()) {
  if (!is.list(section)) {
    cli::cli_abort(c(x = "Section {.var {sectionName}} of {.pkg {nm}} must be a list."), call = call)
  }

  fields <- componentValidationSchema("omop_sap_data_source", call = call)
  fields <- fields[fields$section == sectionName, , drop = FALSE]
  expectedFields <- fields$argument
  required <- fields$argument[fields$required]
  duplicatedFields <- unique(names(section)[duplicated(names(section))])
  if (length(duplicatedFields) > 0) {
    cli::cli_abort(c(
      x = "Duplicated fields in {.var {sectionName}} of {.pkg {nm}}: {duplicatedFields}."
    ), call = call)
  }
  missingFields <- setdiff(required, names(section))
  extraFields <- setdiff(names(section), expectedFields)

  if (length(missingFields) > 0) {
    cli::cli_abort(
      "Missing field in {.var {sectionName}} of {.pkg {nm}}: {.var {missingFields}}.",
      call = call
    )
  }
  if (length(extraFields) > 0) {
    cli::cli_abort(
      "Unexpected field in {.var {sectionName}} of {.pkg {nm}}: {.var {extraFields}}.",
      call = call
    )
  }

  for (field in expectedFields) {
    fieldName <- paste0(nm, "$", sectionName, "$", field)
    value <- section[[field]]
    fieldSpec <- fields[fields$argument == field, , drop = FALSE]
    fieldIsOptional <- !fieldSpec$required[[1]]

    if (is.null(value)) {
      if (fieldIsOptional) {
        value <- NA_character_
      } else {
        cli::cli_abort(c(x = "{.var {fieldName}} of {.pkg {nm}} must not be NULL."), call = call)
      }
    }

    if (fieldIsOptional && is.character(value) && length(value) == 1L && is.na(value)) {
      section[[field]] <- NA_character_
      next
    }

    value <- validateObject(
      value, "omop_sap_data_source", field, call = call, section = sectionName
    )
    omopgenerics::assertCharacter(
      value, length = 1, minNumCharacter = fieldSpec$min_characters[[1]],
      nm = fieldName, call = call
    )
    section[[field]] <- value
  }

  return(section[expectedFields])
}
#' @export
print.omop_sap_data_source <- function(x, description = TRUE, ...) {
  cli_title("Data Sources")
  if (length(x) == 0) {
    cli::cli_inform(c("!" = "{.emph No Data Sources included in this study.}"))
  } else {
    fullName <- purrr::map_chr(x, \(x) x$administrative_details$data_source_name)
    acronym <- purrr::map_chr(x, \(x) x$administrative_details$data_source_acronym)
    nms <- paste0(fullName,  " ({.strong ", acronym, "})")
    names(nms) <- rep("*", length(nms))
    cli::cli_inform(nms)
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
  x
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
