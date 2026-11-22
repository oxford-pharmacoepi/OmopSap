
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
