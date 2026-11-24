
validateInput <- function(x, component, call = parent.frame()) {
  omopgenerics::assertList(x, named = TRUE, call = call)

  requiredFields <- componentValidationSchema(component, call = call)$argument
  presentFields <- names(x)

  # reject duplicated
  duplicatedFields <- unique(presentFields[duplicated(presentFields)])
  if (length(duplicatedFields) > 0) {
    cli::cli_abort(c(x = "Duplicated fields in {.cls {component}}: {duplicatedFields}."), call = call)
  }

  # reject missing
  missingFields <- setdiff(requiredFields, presentFields)
  if (length(missingFields) > 0) {
    cli::cli_abort(c(x = "The following fields are not present in {.cls {component}}: {missingFields}."), call = call)
  }

  # ignore extra
  extraFields <- setdiff(presentFields, requiredFields)
  if (length(extraFields) > 0) {
    cli::cli_inform(c("!" = "Extra fields ignored in {.cls {component}}: {extraFields}."))
  }

  return(unclass(x[requiredFields]))
}

componentValidationSchema <- function(component, call = parent.frame()) {
  omopgenerics::assertCharacter(component, length = 1, call = call)
  sapSchema[[currentSapSchemaVersion()]][[component]]
}

validateObject <- function(x, component, argument, call = parent.frame(), section = NULL) {
  fields <- componentValidationSchema(component, call = call)
  if (!is.null(section)) {
    fields <- fields[fields$section == section, , drop = FALSE]
  }
  type <- fields |>
    dplyr::filter(.data$argument == .env$argument) |>
    dplyr::pull("type")

  if (length(type) == 0) {
    cli::cli_abort(c(x = "Argument {.arg {argument}} does not exist for {.cls {component}}."), call = call)
  }

  fun <- validationFunction(type, call = call)

  fun(x = x, nm = argument, call = call)
}
validationFunction <- function(type, call = parent.frame()) {
  omopgenerics::assertCharacter(type, length = 1, call = call)
  switch (type,
    character = validateCharacter,
    character1 = validateCharacter1,
    text = validateText,
    version = validateVersion
  )
}
validateCharacter <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, nm = nm, call = call)
}
validateCharacter1 <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, length = 1, nm = nm, call = call)
}
validateText <- function(x, nm, call) {
  if (is.character(x) && length(x) > 1) {
    cli::cli_inform(c(i = "{.arg {nm}} can only be length 1, collapsed using `\\n`."))
    x <- paste0(x, collapse = "\n")
  }
  omopgenerics::assertCharacter(x, length = 1, nm = nm, call = call)
}
validateVersion <- function(x, nm, call) {
  omopgenerics::assertCharacter(x, length = 1, nm = nm, call = call)
  if (!grepl("^[0-9.-]+$", x)) {
    cli::cli_abort(c(x = "{.arg {nm}} can only contain numbers and `.` or `-`."))
  }
  return(x)
}

# TODO update the name when validateSap have been deprecated
validateSapArgument <- function(sap, call = parent.frame()) {
  if (!inherits(sap, "omop_sap")) {
    cli::cli_abort(c(
      x = "`sap` must be an `omop_sap` object.",
      i = "Use `createSap()` to create a valid `omop_sap` object."
    ), call = call)
  }
  sap
}

validateSapSchemaVersion <- function(sapSchemaVersion, call = parent.frame()) {
  if (is.null(sapSchemaVersion)) {
    sapSchemaVersion <- currentSapSchemaVersion()
  }
  omopgenerics::assertChoice(
    sapSchemaVersion,
    choices = supportedSapSchemaVersions(),
    length = 1
  )
}

validateArgument <- function(x, nm, type, call = parent.frame()) {
  # different valdations
  fun <- switch(type,
                "date_range" = validateDateRange,
                "omop_tables" = validateOmopTables)

  # execute validation
  fun(x = x, nm = nm, call = call)
}

validateDateRange <- function(x, nm, call = parent.frame()) {
  # try to cast if character
  x <- tryCatch({as.Date(x)}, error = \(e) x)

  # prepare error
  err <- c(
    x = "{.var {nm}} must contain exactly two dates: a start date and an end date.",
    i = "The start date must be on or before the end date.",
    i = "Use NA for either date to leave that bound open."
  )

  if (!inherits(x, "Date")) {
    cli::cli_abort(err, call = call)
  }

  if (length(x) != 2) {
    cli::cli_abort(err, call = call)
  }

  if (!anyNA(x) && x[1] > x[2]) {
    cli::cli_abort(err, call = call)
  }

  return(x)
}

validateOmopTables <- function(x, nm, call = parent.frame()) {
  opts <- c(
    "observation_period", "visit_occurrence", "visit_detail", "specimen",
    "note", "condition_occurrence", "drug_exposure", "procedure_occurrence",
    "device_exposure", "measurement", "observation", "death"
  )
  omopgenerics::assertChoice(x = x, choices = opts, nm = nm, call = call)
}
