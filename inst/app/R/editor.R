# Edit SAP components using the installed schema.
editorChoices <- function(sap) {
  list(
    source_names = names(sap$data_sources),
    cohort_names = names(sap$cohorts),
    codelist_names = names(sap$codelists)
  )
}

editorFields <- function(component, type, version) {
  schemaComponent <- switch(component,
    cohort = "base_cohort",
    inclusion = "cohort_inclusion",
    modification = "data_source_modification",
    source = "data_source",
    component
  )
  fields <- schemaFields(schemaComponent, type = type, version = version)
  fields |>
    dplyr::filter(!.data$argument %in% c("cohort_type", "inclusion_type", "analysis_type",
                                         "data_source_modification_type"))
}

editorTypeInfo <- function(component, version) {
  schemaComponent <- switch(component,
    inclusion = "cohort_inclusion",
    modification = "data_source_modification",
    component
  )
  OmopSap::sapSchemaInfo(schemaComponent, sapSchemaVersion = version)
}

editorValues <- function(fields, input, original = list(), prefix = "field_") {
  for (i in seq_len(nrow(fields))) {
    field <- fields[i, , drop = FALSE]
    if (field$type[[1]] == "cohort_names" && isTRUE(field$required[[1]])) {
      value <- input[[paste0(prefix, field$argument[[1]])]]
      if (!any(!is.na(value) & nzchar(trimws(value)))) {
        stop(paste0(schemaFieldLabel(field), ": select at least one cohort. ",
                    "Add a cohort first if none are available."), call. = FALSE)
      }
    }
  }
  values <- purrr::map(seq_len(nrow(fields)), \(i) {
    field <- fields[i, , drop = FALSE]
    argument <- field$argument[[1]]
    id <- paste0(prefix, argument)
    if (argument %in% names(original)) {
      schemaFieldValue(field, input, id, original[[argument]])
    } else {
      schemaFieldValue(field, input, id)
    }
  })
  return(stats::setNames(values, fields$argument))
}

editorUiFields <- function(fields, values, choices, prefix = "field_") {
  purrr::map(seq_len(nrow(fields)), \(i) {
    field <- fields[i, , drop = FALSE]
    argument <- field$argument[[1]]
    id <- paste0(prefix, argument)
    if (argument %in% names(values)) {
      schemaFieldUi(field, id, values[[argument]], choices)
    } else {
      schemaFieldUi(field, id, choices = choices)
    }
  })
}

editorItem <- function(sap, component, key = NULL, cohort = NULL) {
  if (component == "study") return(unclass(sap$study))
  if (is.null(key)) return(list())
  switch(component,
    source = unlist(unname(sap$data_sources[[key]]), recursive = FALSE),
    modification = sap$data_source_modifications[[as.integer(key)]],
    cohort = sap$cohorts[[key]]$base_cohort,
    inclusion = sap$cohorts[[cohort]]$inclusions[[as.integer(key)]],
    analysis = sap$analyses[[key]]
  )
}

editorSave <- function(sap, component, key, name, type, values, cohort = NULL) {
  version <- sap$sap_schema_version
  if (component == "study") {
    sap$study <- OmopSap::newSapStudy(values, sapSchemaVersion = version)
  } else if (component == "source") {
    fields <- editorFields(component, NULL, version)
    sections <- unique(fields$section)
    source <- stats::setNames(purrr::map(sections, \(section) {
      values[fields$argument[fields$section == section]]
    }), sections)
    sources <- unclass(sap$data_sources)
    if (!is.null(key)) sources[[key]] <- NULL
    acronym <- source$administrative_details$data_source_acronym
    if (acronym %in% names(sources)) stop("A data source with this acronym already exists.")
    sources[[acronym]] <- source
    sap$data_sources <- OmopSap::newSapDataSource(sources, sapSchemaVersion = version)
    if (!is.null(key) && key != acronym) {
      sap <- editorRenameReferences(sap, "source_names", key, acronym)
    }
  } else if (component == "modification") {
    modifications <- unclass(sap$data_source_modifications)
    item <- c(list(data_source_modification_type = type), values)
    if (is.null(key)) modifications <- c(modifications, list(item)) else modifications[[as.integer(key)]] <- item
    sap$data_source_modifications <- OmopSap::newSapDataSourceModification(modifications, sapSchemaVersion = version)
  } else if (component == "cohort") {
    if (!nzchar(name)) stop("Enter a cohort name.")
    cohorts <- unclass(sap$cohorts)
    inclusions <- if (is.null(key)) list() else cohorts[[key]]$inclusions
    if (!is.null(key)) cohorts[[key]] <- NULL
    if (name %in% names(cohorts)) stop("A cohort with this name already exists.")
    cohorts[[name]] <- list(base_cohort = c(list(cohort_type = type), values), inclusions = inclusions)
    sap$cohorts <- OmopSap::newSapCohort(cohorts, sapSchemaVersion = version)
    if (!is.null(key) && key != name) {
      sap <- editorRenameReferences(sap, c("cohort_name", "cohort_names"), key, name)
    }
  } else if (component == "inclusion") {
    cohorts <- unclass(sap$cohorts)
    inclusions <- unclass(cohorts[[cohort]]$inclusions)
    item <- c(list(inclusion_type = type), values)
    if (is.null(key)) inclusions <- c(inclusions, list(item)) else inclusions[[as.integer(key)]] <- item
    cohorts[[cohort]]$inclusions <- OmopSap::newSapCohortInclusion(inclusions, sapSchemaVersion = version)
    sap$cohorts <- OmopSap::newSapCohort(cohorts, sapSchemaVersion = version)
  } else if (component == "analysis") {
    if (!nzchar(name)) stop("Enter an analysis name.")
    analyses <- unclass(sap$analyses)
    if (!is.null(key)) analyses[[key]] <- NULL
    if (name %in% names(analyses)) stop("An analysis with this name already exists.")
    analyses[[name]] <- c(list(analysis_type = type), values)
    sap$analyses <- OmopSap::newSapAnalysis(analyses, sapSchemaVersion = version)
  }
  return(sap)
}

editorRemove <- function(sap, component, key, cohort = NULL) {
  version <- sap$sap_schema_version
  if (component == "source") {
    items <- unclass(sap$data_sources)
    items[[key]] <- NULL
    sap$data_sources <- OmopSap::newSapDataSource(items, sapSchemaVersion = version)
  } else if (component == "modification") {
    items <- unclass(sap$data_source_modifications)[-as.integer(key)]
    sap$data_source_modifications <- OmopSap::newSapDataSourceModification(items, sapSchemaVersion = version)
  } else if (component == "cohort") {
    items <- unclass(sap$cohorts)
    items[[key]] <- NULL
    sap$cohorts <- OmopSap::newSapCohort(items, sapSchemaVersion = version)
  } else if (component == "inclusion") {
    items <- unclass(sap$cohorts)
    items[[cohort]]$inclusions <- unclass(items[[cohort]]$inclusions)[-as.integer(key)]
    sap$cohorts <- OmopSap::newSapCohort(items, sapSchemaVersion = version)
  } else if (component == "analysis") {
    items <- unclass(sap$analyses)
    items[[key]] <- NULL
    sap$analyses <- OmopSap::newSapAnalysis(items, sapSchemaVersion = version)
  } else if (component == "codelist") {
    sap <- OmopSap::removeCodelist(sap, key, validation = "none")
  }
  return(sap)
}

# Update references using the field types in the selected schema.
editorRenameFields <- function(item, component, type, fieldTypes, old, new, version) {
  fields <- schemaFields(component, type, version) |>
    dplyr::filter(.data$type %in% .env$fieldTypes) |>
    dplyr::pull("argument")
  for (field in intersect(fields, names(item))) {
    value <- item[[field]]
    if (is.null(value)) next
    value[!is.na(value) & value == old] <- new
    item[field] <- list(value)
  }
  return(item)
}

editorRenameReferences <- function(sap, fieldTypes, old, new) {
  version <- sap$sap_schema_version
  analyses <- unclass(sap$analyses) |>
    purrr::map(\(item) editorRenameFields(
      item, "analysis", item$analysis_type, fieldTypes, old, new, version
    ))
  cohorts <- unclass(sap$cohorts) |>
    purrr::map(\(item) {
      item$base_cohort <- editorRenameFields(
        item$base_cohort, "base_cohort", item$base_cohort$cohort_type, fieldTypes, old, new, version
      )
      item$inclusions <- unclass(item$inclusions) |>
        purrr::map(\(inclusion) editorRenameFields(
          inclusion, "cohort_inclusion", inclusion$inclusion_type, fieldTypes, old, new, version
        ))
      return(item)
    })
  modifications <- unclass(sap$data_source_modifications) |>
    purrr::map(\(item) editorRenameFields(
      item, "data_source_modification", item$data_source_modification_type, fieldTypes, old, new, version
    ))
  sap$analyses <- OmopSap::newSapAnalysis(analyses, sapSchemaVersion = version)
  sap$cohorts <- OmopSap::newSapCohort(cohorts, sapSchemaVersion = version)
  sap$data_source_modifications <- OmopSap::newSapDataSourceModification(
    modifications, sapSchemaVersion = version
  )
  return(sap)
}

editorCopyName <- function(name, existing) {
  base <- paste0(name, "_copy")
  candidate <- base
  index <- 2L
  while (candidate %in% existing) {
    candidate <- paste0(base, "_", index)
    index <- index + 1L
  }
  return(candidate)
}

editorDuplicate <- function(sap, component, key, cohort = NULL) {
  version <- sap$sap_schema_version
  if (component == "source") {
    values <- editorItem(sap, component, key)
    values$data_source_acronym <- editorCopyName(key, names(sap$data_sources))
    return(editorSave(sap, component, NULL, NULL, NULL, values))
  }
  if (component == "modification") {
    items <- unclass(sap$data_source_modifications)
    index <- as.integer(key)
    items <- append(items, list(items[[index]]), after = index)
    sap$data_source_modifications <- OmopSap::newSapDataSourceModification(items, sapSchemaVersion = version)
  } else if (component == "inclusion") {
    items <- unclass(sap$cohorts)
    inclusions <- unclass(items[[cohort]]$inclusions)
    index <- as.integer(key)
    items[[cohort]]$inclusions <- append(inclusions, list(inclusions[[index]]), after = index)
    sap$cohorts <- OmopSap::newSapCohort(items, sapSchemaVersion = version)
  } else if (component == "cohort") {
    items <- unclass(sap$cohorts)
    items[[editorCopyName(key, names(items))]] <- items[[key]]
    sap$cohorts <- OmopSap::newSapCohort(items, sapSchemaVersion = version)
  } else if (component == "analysis") {
    items <- unclass(sap$analyses)
    items[[editorCopyName(key, names(items))]] <- items[[key]]
    sap$analyses <- OmopSap::newSapAnalysis(items, sapSchemaVersion = version)
  } else if (component == "codelist") {
    items <- unclass(sap$codelists)
    items[[editorCopyName(key, names(items))]] <- items[[key]]
    sap$codelists <- structure(items, class = class(sap$codelists))
  }
  return(sap)
}
