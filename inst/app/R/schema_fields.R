# Render and collect values using the installed schema.
schemaFields <- function(component, type = NULL, version = NULL) {
  if (is.null(version)) {
    return(OmopSap::sapSchemaInfo(component, type = type))
  }
  return(OmopSap::sapSchemaInfo(component, type = type, sapSchemaVersion = version))
}

schemaFieldDefault <- function(field) {
  if ("default_value" %in% names(field)) {
    return(field$default_value[[1]])
  }
  return(NULL)
}

schemaFieldNullable <- function(field) {
  return("default" %in% names(field) && !is.na(field$default[[1]]) &&
           identical(field$default[[1]], "NULL"))
}

schemaFieldLabel <- function(field) {
  label <- gsub("_", " ", field$argument[[1]], fixed = TRUE)
  return(paste0(toupper(substr(label, 1, 1)), substring(label, 2)))
}

schemaFieldChoices <- function(type, choices) {
  return(switch(type,
    cohort_name = choices$cohort_names,
    cohort_names = choices$cohort_names,
    codelist_name = choices$codelist_names,
    source_names = choices$source_names,
    time_interval = c("weeks", "months", "quarters", "years", "overall"),
    prevalence_interval = c("weeks", "months", "quarters", "years"),
    time_point = c("start", "middle", "end"),
    level = c("person", "record"),
    sex = c("Both", "Male", "Female"),
    sex1 = c("Male", "Female"),
    cohort_exit = c("event_end_date", "event_start_date"),
    cohort_overlap = c("merge", "extend"),
    omop_tables = c("observation_period", "visit_occurrence", "visit_detail", "specimen",
                    "note", "condition_occurrence", "drug_exposure", "procedure_occurrence",
                    "device_exposure", "measurement", "observation", "death"),
    NULL
  ))
}

schemaFieldUi <- function(field, id, value, choices = list()) {
  if (missing(value)) value <- schemaFieldDefault(field)
  type <- field$type[[1]]
  label <- schemaFieldLabel(field)
  description <- if ("description" %in% names(field)) field$description[[1]] else NA_character_
  options <- schemaFieldChoices(type, choices)
  selectTypes <- c("cohort_name", "cohort_names", "codelist_name", "source_names",
                   "time_interval", "prevalence_interval", "time_point", "level",
                   "sex", "sex1", "cohort_exit", "cohort_overlap", "omop_tables")
  multiple <- type %in% c("cohort_names", "source_names", "sex", "omop_tables")
  if (type %in% selectTypes) {
    options <- unique(c(options, value))
    if (!multiple) options <- c(stats::setNames("", ""), options)
    control <- shiny::selectizeInput(id, label, choices = options, selected = value,
                                     multiple = multiple, width = "100%")
  } else if (type == "logical1" && schemaFieldNullable(field)) {
    selected <- if (is.null(value)) "" else as.character(value)
    control <- shiny::selectInput(id, label, choices = c("Not set" = "", "Yes" = "TRUE", "No" = "FALSE"),
                                 selected = selected, width = "100%")
  } else if (type == "logical1") {
    control <- shiny::checkboxInput(id, label, value = isTRUE(value), width = "100%")
  } else if (type %in% c("interval", "date_range")) {
    formatted <- if (is.null(value)) "" else paste(as.character(value), collapse = ", ")
    control <- shiny::textInput(id, label, value = formatted, width = "100%",
                                placeholder = if (type == "interval") "0, Inf" else "YYYY-MM-DD, YYYY-MM-DD")
  } else if (type %in% c("intervals", "strata")) {
    formatted <- if (is.null(value)) "" else paste(purrr::map_chr(value, \(x) {
      paste(as.character(x), collapse = ", ")
    }), collapse = "\n")
    control <- shiny::textAreaInput(id, label, value = formatted, rows = 3, width = "100%",
                                    placeholder = "One group per line, values separated by commas")
  } else if (type %in% c("character", "character_vector", "omop_type_concept_ids")) {
    formatted <- if (is.null(value)) "" else paste(as.character(value), collapse = "\n")
    control <- shiny::textAreaInput(id, label, value = formatted, rows = 3, width = "100%",
                                    placeholder = "One value per line")
  } else if (type == "text") {
    formatted <- if (is.null(value) || (length(value) == 1 && is.na(value))) "" else value
    control <- shiny::textAreaInput(id, label, value = formatted, rows = 3, width = "100%")
  } else if (type %in% c("character1", "version", "integer", "positive_integer", "date")) {
    formatted <- if (is.null(value) || (length(value) == 1 && is.na(value))) "" else as.character(value)
    control <- shiny::textInput(id, label, value = formatted, width = "100%")
  } else {
    stop(paste("Unsupported schema field type:", type), call. = FALSE)
  }
  return(shiny::tagList(
    control,
    if (!is.na(description) && nzchar(description)) shiny::div(class = "form-text", description)
  ))
}

schemaFieldLines <- function(value) {
  if (is.null(value) || !nzchar(trimws(value))) return(character())
  lines <- trimws(strsplit(value, "\n", fixed = TRUE)[[1]])
  return(lines[nzchar(lines)])
}

schemaFieldPair <- function(value, type, label) {
  parts <- trimws(strsplit(value, ",", fixed = TRUE)[[1]])
  if (length(parts) != 2) stop(paste(label, "must have two comma-separated values."), call. = FALSE)
  if (type == "date_range") {
    parts[parts %in% c("", "NA")] <- NA_character_
    dates <- suppressWarnings(as.Date(parts, format = "%Y-%m-%d"))
    if (any(!is.na(parts) & (is.na(dates) | format(dates, "%Y-%m-%d") != parts))) {
      stop(paste(label, "must contain dates in YYYY-MM-DD format or NA."), call. = FALSE)
    }
    return(dates)
  }
  numbers <- suppressWarnings(as.numeric(parts))
  if (anyNA(numbers)) stop(paste(label, "must contain two numbers."), call. = FALSE)
  return(numbers)
}

schemaFieldNumericValue <- function(value, original) {
  if (missing(original)) return(value)
  if (is.numeric(value) && is.numeric(original) &&
      identical(as.numeric(value), as.numeric(original))) return(original)
  if (is.list(value) && is.list(original) && length(value) == length(original)) {
    unchanged <- purrr::map2_lgl(value, original, \(x, y) {
      is.numeric(x) && is.numeric(y) && identical(as.numeric(x), as.numeric(y))
    })
    if (all(unchanged)) return(original)
  }
  return(value)
}

schemaFieldValue <- function(field, input, id, original) {
  type <- field$type[[1]]
  label <- schemaFieldLabel(field)
  value <- input[[id]]
  nullable <- schemaFieldNullable(field)
  if (type == "logical1") {
    if (nullable && (is.null(value) || identical(value, ""))) return(NULL)
    return(isTRUE(value) || identical(value, "TRUE"))
  }
  if (type %in% c("cohort_names", "source_names", "sex", "omop_tables")) {
    value <- as.character(value)
    value <- value[!is.na(value) & nzchar(value)]
    if (length(value) == 0 && nullable) return(NULL)
    return(value)
  }
  if (is.null(value) || !nzchar(trimws(value))) {
    if (nullable) return(NULL)
    if (type %in% c("character", "character_vector")) return(character())
    if (type == "omop_type_concept_ids") return(numeric())
    if (type %in% c("intervals", "strata")) return(list())
    if ("required" %in% names(field) && !is.na(field$required[[1]]) && !field$required[[1]]) {
      if (!missing(original) && is.character(original) && length(original) == 1 &&
          (is.na(original) || identical(original, ""))) return(original)
      return(NA_character_)
    }
    return("")
  }
  if (type %in% c("integer", "positive_integer")) {
    number <- suppressWarnings(as.numeric(trimws(value)))
    if (is.na(number)) stop(paste(label, "must be a number."), call. = FALSE)
    return(schemaFieldNumericValue(number, original))
  }
  if (type == "date") {
    date <- suppressWarnings(as.Date(value, format = "%Y-%m-%d"))
    if (is.na(date) || format(date, "%Y-%m-%d") != value) {
      stop(paste(label, "must be a date in YYYY-MM-DD format."), call. = FALSE)
    }
    return(date)
  }
  if (type == "date_range") return(schemaFieldPair(value, type, label))
  if (type == "interval") {
    return(schemaFieldNumericValue(schemaFieldPair(value, type, label), original))
  }
  if (type == "intervals") {
    intervals <- purrr::map(schemaFieldLines(value), \(x) schemaFieldPair(x, "interval", label))
    return(schemaFieldNumericValue(intervals, original))
  }
  if (type == "strata") {
    return(purrr::map(schemaFieldLines(value), \(x) {
      parts <- trimws(strsplit(x, ",", fixed = TRUE)[[1]])
      if (any(!nzchar(parts))) stop(paste(label, "contains an empty column name."), call. = FALSE)
      return(parts)
    }))
  }
  if (type %in% c("character", "character_vector")) return(schemaFieldLines(value))
  if (type == "omop_type_concept_ids") {
    numbers <- suppressWarnings(as.numeric(schemaFieldLines(value)))
    if (anyNA(numbers)) stop(paste(label, "must contain numbers."), call. = FALSE)
    return(schemaFieldNumericValue(numbers, original))
  }
  return(value)
}
