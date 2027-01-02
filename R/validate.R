# Constructors and replacement methods share field and value validation.
validateInput <- function(x,
                          component,
                          call = parent.frame(),
                          section = NULL,
                          version = currentSapSchemaVersion(),
                          extra = c("ignore", "error"),
                          typeId = NULL) {
  extra <- match.arg(extra)
  if (component %in% c(
    "omop_sap_cohort", "omop_sap_base_cohort", "omop_sap_cohort_inclusion"
  )) {
    return(validateYamlInput(x, component, typeId, version, extra, call))
  }
  fields <- componentValidationSchema(component, call = call, version = version, typeId = typeId)
  sectioned <- "section" %in% names(fields) && any(!is.na(fields$section))
  outer <- sectioned && is.null(section)
  if (outer) {
    fields <- dplyr::tibble(argument = unique(fields$section), required = TRUE)
  } else if (!is.null(section)) {
    fields <- fields |>
      dplyr::filter(.data$section == .env$section)
    if (nrow(fields) == 0) {
      cli::cli_abort("Unknown section {.val {section}} for {.cls {component}}.", call = call)
    }
  } else {
    fields <- fields |>
      dplyr::filter(!grepl("\\.", .data$argument))
  }
  omopgenerics::assertList(x, na = TRUE, call = call)
  if (length(x) > 0 && (is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))))) {
    cli::cli_abort("{.arg x} must be a named list with non-empty names.", call = call)
  }
  present <- names(x)
  duplicates <- unique(present[duplicated(present)])
  if (length(duplicates) > 0) {
    label <- if (outer) "Duplicated sections" else "Duplicated fields"
    cli::cli_abort("{label} in {.cls {component}}: {duplicates}.", call = call)
  }

  # Fill omitted arguments before checking required fields.
  x <- unclass(x)
  if ("default" %in% names(fields)) {
    defaults <- !is.na(fields$default) & !(fields$argument %in% present)
    x[fields$argument[defaults]] <- fields$default_value[defaults]
    present <- names(x)
  }
  required <- if ("required" %in% names(fields)) fields$required else rep(TRUE, nrow(fields))
  missing <- setdiff(fields$argument[required], present)
  if (length(missing) > 0) {
    label <- if (outer) {
      "Missing section"
    } else if (!is.null(section)) {
      "Missing field"
    } else {
      "Missing compulsory fields"
    }
    message <- c(x = "{label} in {.cls {component}}: {missing}.")
    families <- c(
      omop_sap_base_cohort = "cohort", omop_sap_cohort_inclusion = "cohort_inclusion",
      omop_sap_analysis = "analysis"
    )
    if (!is.null(typeId) && component %in% names(families)) {
      missingArguments <- gsub("_([a-z])", "\\U\\1", missing, perl = TRUE)
      hint <- paste0('sapTypeInfo("', families[[component]], '", "', typeId, '")')
      message <- c(
        x = "Missing arguments for {.val {typeId}}: {.arg {missingArguments}}.",
        i = "Use {.code {hint}} to see the arguments and defaults."
      )
    }
    cli::cli_abort(message, call = call)
  }
  unexpected <- setdiff(present, fields$argument)
  if (length(unexpected) > 0) {
    if (extra == "error") {
      label <- if (outer) {
        "Unexpected section"
      } else if (!is.null(section)) {
        "Unexpected field"
      } else {
        "Extra not allowed fields"
      }
      cli::cli_abort("{label} in {.cls {component}}: {unexpected}.", call = call)
    }
    cli::cli_inform(c("!" = "Extra fields ignored in {.cls {component}}: {unexpected}."))
  }
  x[setdiff(fields$argument, present)] <- list(NA_character_)

  return(x[fields$argument])
}

validateYamlInput <- function(x, component, typeId, version, extra, call) {
  fields <- switch(
    component,
    omop_sap_cohort = cohortDefinition$fields,
    omop_sap_base_cohort = if (is.null(typeId)) {
      baseCohortDefinition$common_fields
    } else {
      componentFields("base_cohort", typeId)
    },
    omop_sap_cohort_inclusion = if (is.null(typeId)) {
      cohortInclusionDefinition$common_fields
    } else {
      componentFields("cohort_inclusion", typeId)
    }
  )
  arguments <- purrr::map_chr(fields, "json_argument")
  omopgenerics::assertList(x, na = TRUE, call = call)
  if (length(x) > 0 && (is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))))) {
    cli::cli_abort("{.arg x} must be a named list with non-empty names.", call = call)
  }
  duplicates <- unique(names(x)[duplicated(names(x))])
  if (length(duplicates) > 0) {
    cli::cli_abort("Duplicated fields in {.cls {component}}: {duplicates}.", call = call)
  }

  present <- names(x)
  for (field in fields) {
    argument <- field$json_argument
    if (!argument %in% present && "default" %in% names(field)) {
      x[argument] <- list(yamlFieldDefault(field))
      present <- c(present, argument)
    }
  }
  required <- purrr::map_lgl(fields, \(field) isTRUE(field$required))
  missing <- setdiff(arguments[required], present)
  if (length(missing) > 0) {
    cli::cli_abort("Missing compulsory fields in {.cls {component}}: {missing}.", call = call)
  }
  unexpected <- setdiff(present, arguments)
  if (length(unexpected) > 0 && identical(extra, "error")) {
    cli::cli_abort("Extra not allowed fields in {.cls {component}}: {unexpected}.", call = call)
  }
  if (length(unexpected) > 0) {
    cli::cli_inform(c("!" = "Extra fields ignored in {.cls {component}}: {unexpected}."))
    x[unexpected] <- NULL
  }
  missingFields <- setdiff(arguments, names(x))
  x[missingFields] <- rep(list(NA_character_), length(missingFields))

  return(x[arguments])
}

yamlFieldDefault <- function(field) {
  value <- field$default
  input <- field$input
  if (identical(input$type, "numeric") && is.list(value)) {
    value <- unlist(value, use.names = FALSE)
  }
  if (identical(input$type, "date") && is.list(value)) {
    value <- unlist(value, use.names = FALSE)
    value <- as.Date(rep(NA_character_, length(value)))
  }
  return(value)
}

yamlObjectField <- function(component, argument, typeId, call) {
  fields <- switch(
    component,
    omop_sap_cohort = cohortDefinition$fields,
    omop_sap_base_cohort = if (is.null(typeId)) {
      baseCohortDefinition$common_fields
    } else {
      componentFields("base_cohort", typeId)
    },
    omop_sap_cohort_inclusion = if (is.null(typeId)) {
      cohortInclusionDefinition$common_fields
    } else {
      componentFields("cohort_inclusion", typeId)
    }
  )
  matches <- purrr::keep(fields, \(field) identical(field$json_argument, argument))
  if (length(matches) != 1L) {
    cli::cli_abort("Argument {.arg {argument}} does not exist for {.cls {component}}.", call = call)
  }
  return(matches[[1]])
}

validateYamlInputValue <- function(x, input, nm, call) {
  inputType <- input$type
  if (identical(inputType, "character")) {
    x <- omopgenerics::assertCharacter(
      x,
      length = input$length,
      empty = input$empty %||% TRUE,
      unique = input$unique %||% FALSE,
      minNumCharacter = input$min_character_count %||% 0,
      nm = nm,
      call = call
    )
  } else if (identical(inputType, "numeric")) {
    x <- omopgenerics::assertNumeric(
      x,
      length = input$length,
      integerish = input$integerish %||% FALSE,
      min = input$minimum %||% -Inf,
      max = input$maximum %||% Inf,
      unique = input$unique %||% FALSE,
      nm = nm,
      call = call
    )
  } else if (identical(inputType, "logical")) {
    x <- omopgenerics::assertLogical(
      x,
      length = input$length,
      nm = nm,
      call = call
    )
  } else if (identical(inputType, "date")) {
    if (is.character(x)) {
      x <- parseDate(x, nm = nm, call = call)
    }
    validRange <- inherits(x, "Date") && length(x) == (input$length %||% length(x)) &&
      !any(!is.na(x) & !is.finite(as.numeric(x))) &&
      (length(x) != 2L || anyNA(x) || x[[1]] <= x[[2]])
    if (!validRange) {
      cli::cli_abort("{.arg {nm}} must contain valid date values.", call = call)
    }
  } else if (identical(inputType, "choice")) {
    choices <- input$accepted_values
    if (is.null(choices) && !is.null(input$accepted_values_from)) {
      choices <- schemaTypes(input$accepted_values_from)
    }
    x <- omopgenerics::assertChoice(
      x,
      choices = choices,
      length = input$length,
      unique = input$unique %||% FALSE,
      nm = nm,
      call = call
    )
  } else if (identical(inputType, "age_group")) {
    x <- omopgenerics::validateAgeGroupArgument(x, nm = nm, call = call)
  } else if (inputType %in% c("cohort_name", "codelist_name")) {
    x <- omopgenerics::assertCharacter(
      x,
      length = input$length,
      unique = input$unique %||% FALSE,
      minNumCharacter = 1,
      nm = nm,
      call = call
    )
  } else if (identical(inputType, "strata")) {
    x <- validateStrata(x, nm = nm, call = call)
  } else {
    cli::cli_abort("Unknown YAML input type {.val {inputType}}.", call = call)
  }
  if (is.atomic(x)) {
    x <- unname(x)
  }
  return(x)
}

componentValidationSchema <- function(component,
                                      call = parent.frame(),
                                      version = currentSapSchemaVersion(),
                                      typeId = NULL) {
  omopgenerics::assertCharacter(component, length = 1, call = call)
  omopgenerics::assertCharacter(version, length = 1, call = call)
  if (is.null(sapSchema[[version]])) {
    cli::cli_abort("Unknown SAP schema version: {.val {version}}.", call = call)
  }
  registry <- sapComponentRegistry[[version]]
  aliases <- rlang::set_names(registry$component, registry$object)
  if (component %in% names(aliases)) {
    component <- aliases[[component]]
  }
  fields <- sapSchema[[version]][[component]]
  if (is.null(fields)) {
    cli::cli_abort("Unknown SAP component {.val {component}}.", call = call)
  }
  fields <- dplyr::as_tibble(fields)
  if (!"argument" %in% names(fields)) {
    return(fields)
  }
  if ("type_id" %in% names(fields)) {
    fields <- fields |>
      dplyr::filter(is.na(.data$type_id) | !nzchar(.data$type_id) | .data$type_id %in% .env$typeId)
  }
  paths <- if ("section" %in% names(fields)) paste(fields$section, fields$argument) else fields$argument
  if (anyDuplicated(paths)) {
    cli::cli_abort("A field is defined more than once for {.cls {component}}.", call = call)
  }

  return(fields)
}

validateObject <- function(x,
                           component,
                           argument,
                           call = parent.frame(),
                           section = NULL,
                           version = currentSapSchemaVersion(),
                           typeId = NULL) {
  omopgenerics::assertCharacter(argument, length = 1, call = call)
  if (component %in% c(
    "omop_sap_cohort", "omop_sap_base_cohort", "omop_sap_cohort_inclusion"
  )) {
    field <- yamlObjectField(component, argument, typeId, call)
    optional <- !isTRUE(field$required)
    if (optional && is.null(x)) {
      return(NA_character_)
    }
    if (is.null(x)) {
      cli::cli_abort("{.arg {argument}} must not be NULL.", call = call)
    }
    inputType <- field$input$type
    if (identical(inputType, "object")) {
      return(validateBaseCohort(x, argument, call, version))
    }
    if (identical(inputType, "list") && identical(field$input$class, "cohort_inclusion")) {
      return(validateCohortInclusions(x, argument, call, version))
    }
    return(validateYamlInputValue(x, field$input, argument, call))
  }
  fields <- componentValidationSchema(component, call = call, version = version, typeId = typeId)
  if (!is.null(section)) {
    fields <- fields |>
      dplyr::filter(.data$section == .env$section)
  }
  field <- fields |>
    dplyr::filter(.data$argument == .env$argument)
  if (nrow(field) == 0) {
    cli::cli_abort("Argument {.arg {argument}} does not exist for {.cls {component}}.", call = call)
  }
  if (nrow(field) != 1L) {
    cli::cli_abort("Argument {.arg {argument}} is defined more than once for {.cls {component}}.", call = call)
  }
  nullable <- "default" %in% names(field) && identical(field$default[[1]], "NULL")
  if (nullable && is.null(x)) {
    return(NULL)
  }
  optional <- "required" %in% names(field) && !field$required[[1]]
  if (optional && (is.null(x) || (is.character(x) && length(x) == 1L && is.na(x)))) {
    return(NA_character_)
  }
  if (is.null(x)) {
    cli::cli_abort("{.arg {argument}} must not be NULL.", call = call)
  }
  type <- field$type[[1]]
  fun <- validationFunction(type, call = call)
  if ("version" %in% names(formals(fun))) {
    x <- fun(x = x, nm = argument, call = call, version = version)
  } else {
    x <- fun(x = x, nm = argument, call = call)
  }
  if ("min_characters" %in% names(field) && !is.na(field$min_characters[[1]])) {
    omopgenerics::assertCharacter(x, minNumCharacter = field$min_characters[[1]], nm = argument, call = call)
  }
  if (is.atomic(x)) {
    x <- unname(x)
  }
  return(x)
}

validationFunction <- function(type, call = parent.frame()) {
  omopgenerics::assertCharacter(type, length = 1, call = call)
  validators <- list(
    character = validateCharacter,
    character1 = validateCharacter1,
    text = validateText,
    version = validateVersion,
    schemaversion = validateSchemaVersionValue,
    datetime = validateDatetime,
    study = validateStudy,
    data_sources = validateDataSources,
    codelists = validateCodelists,
    data_source_modifications = validateModifications,
    cohorts = validateCohorts,
    base_cohort = validateBaseCohort,
    cohort_inclusions = validateCohortInclusions,
    cohort_type = validateCohortType,
    cohort_inclusion_type = validateCohortInclusionType,
    analysis_type = validateAnalysisType,
    interval = validateInterval,
    intervals = validateIntervals,
    positive_integer = validatePositiveInteger,
    integer = validateInteger,
    logical1 = validateLogical1,
    date = validateDate,
    strata = validateStrata,
    time_interval = validateTimeInterval,
    prevalence_interval = validatePrevalenceInterval,
    time_point = validateTimePoint,
    level = validateLevel,
    sex = validateSex,
    sex1 = validateSex1,
    cohort_exit = validateCohortExit,
    cohort_overlap = validateCohortOverlap,
    analyses = validateAnalyses,
    codelist_type = validateCodelistType,
    data_frame = validateDataFrame,
    modification_type = validateModificationType,
    source_names = validateSourceNames,
    cohort_name = validateCharacter1,
    cohort_names = validateCohortNames,
    codelist_name = validateCharacter1,
    date_range = validateDateRange,
    omop_tables = validateOmopTables,
    omop_type_concept_ids = validateOmopTypeConceptIds,
    type_id = validateCharacter1,
    character_vector = validateCharacter,
    object = validateNamedList
  )
  fun <- validators[[type]]
  if (is.null(fun)) {
    cli::cli_abort("Unknown SAP value type {.val {type}}.", call = call)
  }

  return(fun)
}
validateCharacter <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, nm = nm, call = call)
}
validateCharacter1 <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, length = 1, nm = nm, call = call)
}
validateText <- function(x, nm, call) {
  # Validate before collapsing so missing values cannot turn into literal 'NA'.
  omopgenerics::assertCharacter(x, nm = nm, call = call)
  if (length(x) > 1L) {
    cli::cli_inform(c(i = "{.arg {nm}} can only be length 1, collapsed using `\\n`."))
    x <- paste0(x, collapse = "\n")
  }
  return(validateCharacter1(x, nm, call))
}
validateVersion <- function(x, nm, call) {
  x <- validateCharacter1(x, nm, call)
  if (!grepl("^[0-9.-]+$", x)) {
    cli::cli_abort("{.arg {nm}} can only contain numbers and `.` or `-`.", call = call)
  }
  return(x)
}
validateSchemaVersionValue <- function(x, nm, call) {
  validateSapSchemaVersion(x, call = call)
}
validateDatetime <- function(x, nm, call) {
  x <- validateCharacter1(x, nm, call)
  clock <- substr(x, 1, 19)
  parsed <- suppressWarnings(as.POSIXct(clock, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC"))
  pattern <- paste0(
    "^[0-9]{4}-[0-9]{2}-[0-9]{2}T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]",
    "[+-]([01][0-9]|2[0-3])[0-5][0-9]$"
  )
  if (!grepl(pattern, x) || is.na(parsed) || format(parsed, "%Y-%m-%dT%H:%M:%S", tz = "UTC") != clock) {
    cli::cli_abort("{.arg {nm}} must be a date-time with a timezone offset (YYYY-MM-DDTHH:MM:SS+0000).", call = call)
  }
  return(x)
}
validateStudy <- function(x, nm, call, version) {
  newSapStudy(x, sapSchemaVersion = version)
}
validateDataSources <- function(x, nm, call, version) {
  newSapDataSource(x, sapSchemaVersion = version)
}
validateCodelists <- function(x, nm, call, version) {
  prepareCodelists(x, call = call, version = version)
}
validateModifications <- function(x, nm, call, version) {
  newSapDataSourceModification(x)
}
validateCohorts <- function(x, nm, call, version) {
  if (inherits(x, "omop_sap_cohort")) {
    return(x)
  }
  return(newSapCohort(x, sapSchemaVersion = version))
}
validateCohortInclusions <- function(x, nm, call, version) {
  if (inherits(x, "omop_sap_cohort_inclusion")) {
    return(x)
  }
  return(newSapCohortInclusion(x, sapSchemaVersion = version))
}
validateCohortType <- function(x, nm, call, version) {
  omopgenerics::assertChoice(x, schemaTypes("cohort", version = version), length = 1, nm = nm, call = call)
}
validateCohortInclusionType <- function(x, nm, call, version) {
  omopgenerics::assertChoice(x, schemaTypes("cohort_inclusion", version = version), length = 1, nm = nm, call = call)
}
validateAnalyses <- function(x, nm, call, version) {
  if (inherits(x, "omop_sap_analysis")) {
    return(x)
  }
  return(newSapAnalysis(x, sapSchemaVersion = version))
}
validateAnalysisType <- function(x, nm, call, version) {
  omopgenerics::assertChoice(x, schemaTypes("analysis"), length = 1, nm = nm, call = call)
}
validateCodelistType <- function(x, nm, call, version) {
  omopgenerics::assertChoice(x, schemaTypes("codelist", version = version), length = 1, nm = nm, call = call)
}
validateDataFrame <- function(x, nm, call) {
  if (!is.data.frame(x)) {
    cli::cli_abort("{.arg {nm}} must be a data frame.", call = call)
  }
  return(x)
}
validateModificationType <- function(x, nm, call) {
  omopgenerics::assertChoice(
    x,
    choices = names(dataSourceModificationDefinitions),
    length = 1,
    nm = nm,
    call = call
  )
}
validateSourceNames <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, unique = TRUE, minNumCharacter = 1, nm = nm, call = call)
  return(sort(unname(x)))
}
validateCohortNames <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, empty = FALSE, unique = TRUE, minNumCharacter = 1, nm = nm, call = call)
  return(unname(x))
}
validateNamedList <- function(x, nm, call) {
  omopgenerics::assertList(x, named = TRUE, na = TRUE, nm = nm, call = call)
}
validateSapArgument <- function(sap, call = parent.frame()) {
  if (!inherits(sap, "omop_sap")) {
    cli::cli_abort(c(x = "`sap` must be an `omop_sap` object.",
                    i = "Use `createSap()` to create a valid `omop_sap` object."), call = call)
  }
  return(sap)
}
validateSapSchemaVersion <- function(sapSchemaVersion, call = parent.frame()) {
  if (is.null(sapSchemaVersion)) {
    sapSchemaVersion <- currentSapSchemaVersion()
  }
  omopgenerics::assertChoice(sapSchemaVersion, choices = supportedSapSchemaVersions(), length = 1, call = call)
}
validateArgument <- function(x, nm, type, call = parent.frame()) {
  x <- validationFunction(type, call = call)(x = x, nm = nm, call = call)
  if (is.atomic(x)) {
    x <- unname(x)
  }
  return(x)
}
parseDate <- function(x, nm, call = parent.frame()) {
  dates <- tryCatch(as.Date(x, format = "%Y-%m-%d"), error = function(e) NULL)
  if (is.null(dates) || (is.character(x) &&
      any(!is.na(x) & (is.na(dates) | format(dates, "%Y-%m-%d") != x)))) {
    cli::cli_abort("{.arg {nm}} must contain valid dates in YYYY-MM-DD format or NA.", call = call)
  }
  return(unname(dates))
}
validateDateRange <- function(x, nm, call = parent.frame()) {
  if (is.character(x)) {
    x <- parseDate(x, nm = nm, call = call)
  }
  if (!inherits(x, "Date") || length(x) != 2L ||
      any(!is.na(x) & !is.finite(as.numeric(x))) || (!anyNA(x) && x[1] > x[2])) {
    cli::cli_abort(c(x = "{.arg {nm}} must contain exactly two dates: a start date and an end date.",
                    i = "The start date must be on or before the end date.",
                    i = "Use NA for either date to leave that bound open."), call = call)
  }
  return(x)
}
validateInterval <- function(x, nm, call) {
  omopgenerics::assertNumeric(x, length = 2, nm = nm, call = call)
  if (x[1] > x[2]) {
    cli::cli_abort("{.arg {nm}} must have its lower bound before or equal to its upper bound.", call = call)
  }
  return(unname(x))
}
validateIntervals <- function(x, nm, call) {
  omopgenerics::assertList(x, nm = nm, call = call)
  purrr::map(x, validateInterval, nm = nm, call = call) |>
    unname()
}
validatePositiveInteger <- function(x, nm, call) {
  omopgenerics::assertNumeric(x, min = 0, integerish = TRUE, length = 1, nm = nm, call = call)
}
validateInteger <- function(x, nm, call) {
  omopgenerics::assertNumeric(x, integerish = TRUE, length = 1, nm = nm, call = call)
}
validateDate <- function(x, nm, call) {
  if (is.character(x)) {
    x <- parseDate(x, nm = nm, call = call)
  }
  if (!inherits(x, "Date") || length(x) != 1L || anyNA(x) || !is.finite(as.numeric(x))) {
    cli::cli_abort("{.arg {nm}} must be one valid date.", call = call)
  }
  return(x)
}
validateStrata <- function(x, nm, call) {
  omopgenerics::assertList(x, nm = nm, call = call)
  x <- purrr::map(x, \(columns) {
    omopgenerics::assertCharacter(columns, empty = FALSE, minNumCharacter = 1, nm = nm, call = call)
    return(unname(columns))
  }) |>
    unname()
  return(x)
}
validateTimeInterval <- function(x, nm, call) {
  omopgenerics::assertChoice(
    x, c("weeks", "months", "quarters", "years", "overall"), length = 1, nm = nm, call = call
  )
}
validatePrevalenceInterval <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("weeks", "months", "quarters", "years"), length = 1, nm = nm, call = call)
}
validateTimePoint <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("start", "middle", "end"), length = 1, nm = nm, call = call)
}
validateLevel <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("person", "record"), length = 1, nm = nm, call = call)
}
validateLogical1 <- function(x, nm, call) {
  omopgenerics::assertLogical(x, length = 1, nm = nm, call = call)
}
validateSex <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("Both", "Male", "Female"), unique = TRUE, nm = nm, call = call)
}
validateSex1 <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("Male", "Female"), length = 1, nm = nm, call = call)
}
validateCohortExit <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("event_end_date", "event_start_date"), length = 1, nm = nm, call = call)
}
validateCohortOverlap <- function(x, nm, call) {
  omopgenerics::assertChoice(x, c("merge", "extend"), length = 1, nm = nm, call = call)
}
validateOmopTables <- function(x, nm, call = parent.frame()) {
  choices <- c(
    "observation_period", "visit_occurrence", "visit_detail", "specimen",
    "note", "condition_occurrence", "drug_exposure", "procedure_occurrence",
    "device_exposure", "measurement", "observation", "death"
  )
  omopgenerics::assertChoice(x, choices = choices, nm = nm, call = call)
  omopgenerics::assertCharacter(x, empty = FALSE, unique = TRUE, nm = nm, call = call)
  return(sort(unname(x)))
}
validateOmopTypeConceptIds <- function(x, nm, call = parent.frame()) {
  if (!is.numeric(x) || length(x) == 0 || anyNA(x) ||
      any(!is.finite(x) | x < 1 | x != floor(x) | x > .Machine$integer.max)) {
    cli::cli_abort("{.arg {nm}} must contain positive whole-number OMOP concept IDs.", call = call)
  }
  return(sort(unique(as.integer(x))))
}
validateDirectory <- function(x, nm = "path", call = parent.frame()) {
  omopgenerics::assertCharacter(x, length = 1, minNumCharacter = 1, nm = nm, call = call)
  if (!dir.exists(x)) {
    cli::cli_inform(c("!" = "Directory does not exist, attempting to create."))
    dir.create(path = x, showWarnings = FALSE, recursive = TRUE)
    if (!dir.exists(x)) {
      cli::cli_abort(c(x = "Directory could not be created."), call = call)
    }
  }
  return(x)
}
# input validations
validateField <- function(x,
                          field,
                          required,
                          input,
                          call = parent.frame()) {
  if (!isTRUE(required) && (is.null(x) || (is.character(x) && length(x) == 1L && is.na(x)))) {
    return(NA_character_)
  }

  x <- switch(
    input$type,
    character = .validateCharacter(x, input, field, call),
    text = .validateText(x, input, field, call),
    numeric = .validateNumeric(x, input, field, call),
    logical = .validateLogical(x, input, field, call),
    date = .validateDate(x, input, field, call),
    choice = .validateChoice(x, input, field, call),
    concept_id = validateOmopTypeConceptIds(x, nm = field, call = call),
    source_name = validateFieldSourceName(x, field, call),
    cohort_name = validateCohortNames(x, nm = field, call = call),
    strata = validateStrata(x, nm = field, call = call),
    cli::cli_abort("Unknown input type {.val {input$type}} for {.arg {field}}.", call = call)
  )
  if (is.atomic(x)) {
    x <- unname(x)
  }
  return(x)
}
.validateCharacter <- function(x, input, nm, call) {
  omopgenerics::assertCharacter(
    x = x,
    length = input$length,
    minNumCharacter = input$min_character_count %||% 0,
    unique = input$unique %||% FALSE,
    empty = input$empty %||% TRUE,
    nm = nm,
    call = call
  )
  if (!is.null(input$pattern) && any(!grepl(input$pattern, x))) {
    message <- input$pattern_message %||% "does not match the required format"
    cli::cli_abort("{.arg {nm}} {message}.", call = call)
  }
  if (isTRUE(input$sort)) {
    x <- sort(x)
  }
  return(x)
}
.validateText <- function(x, input, nm, call) {
  omopgenerics::assertCharacter(x = x, nm = nm, call = call)
  if (length(x) != 1L) {
    cli::cli_inform(c(i = "{.arg {nm}} can only be length 1, collapsed using `\\n`."))
    x <- paste0(x, collapse = "\n")
  }
  omopgenerics::assertCharacter(
    x = x,
    length = 1,
    minNumCharacter = input$min_character_count %||% 0,
    nm = nm,
    call = call
  )
  return(x)
}
.validateNumeric <- function(x, input, nm, call) {
  omopgenerics::assertNumeric(
    x = x,
    length = input$length,
    min = input$minimum %||% -Inf,
    max = input$maximum %||% Inf,
    integerish = input$integerish %||% FALSE,
    nm = nm,
    call = call
  )
  if (isTRUE(input$unique) && anyDuplicated(x)) {
    cli::cli_abort("{.arg {nm}} must contain unique values.", call = call)
  }
  if (isTRUE(input$sort)) {
    x <- sort(x)
  }
  return(x)
}
.validateLogical <- function(x, input, nm, call) {
  omopgenerics::assertLogical(x, length = input$length, nm = nm, call = call)
  return(x)
}
.validateDate <- function(x, input, nm, call) {
  if (identical(input$length, 2L) && isTRUE(input$allow_missing_bound)) {
    x <- validateDateRange(x, nm = nm, call = call)
  } else {
    if (!inherits(x, "Date")) {
      omopgenerics::assertCharacter(x, length = input$length, nm = nm, call = call)
    } else if (!is.null(input$length) && length(x) != input$length) {
      cli::cli_abort("{.arg {nm}} must have length {input$length}.", call = call)
    }
    x <- purrr::map(x, validateDate, nm = nm, call = call)
    x <- as.Date(purrr::map_dbl(x, as.numeric), origin = "1970-01-01")
  }
  return(x)
}
.validateChoice <- function(x, input, nm, call) {
  acceptedValues <- input[["accepted_values"]]
  acceptedValuesFrom <- input[["accepted_values_from"]]
  if (is.null(acceptedValues) && identical(acceptedValuesFrom, "data_source_modifications")) {
    acceptedValues <- names(dataSourceModificationDefinitions)
  }
  if (is.null(acceptedValues) && identical(acceptedValuesFrom, "analyses")) {
    acceptedValues <- names(analysisDefinitions)
  }
  omopgenerics::assertChoice(
    x = x,
    choices = unlist(acceptedValues, use.names = FALSE),
    length = input$length,
    empty = input$empty %||% TRUE,
    unique = input$unique %||% FALSE,
    nm = nm,
    call = call
  )
  if (isTRUE(input$sort)) {
    x <- sort(x)
  }
  return(x)
}
validateFieldSourceName <- function(x, nm, call) {
  if (is.list(x) && length(x) == 0L) {
    x <- character()
  }
  return(validateSourceNames(x, nm = nm, call = call))
}
