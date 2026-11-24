sourceDescription <- function(acronym) {
  list(
    administrative_details = list(
      data_source_name = paste("Data source", acronym),
      data_source_acronym = acronym
    ),
    data_collection = list(geography = c("England", "Wales")),
    omop_standardisation = list()
  )
}

test_that("createSapDataSource creates a complete structure from minimal input", {
  source <- createSapDataSource("Example data source", "EDS")

  expect_identical(class(source), c("omop_sap_data_source", "list"))
  expect_named(source, "EDS")
  expect_named(source$EDS, c("administrative_details", "data_collection", "omop_standardisation"))
  expect_identical(source$EDS$administrative_details$data_source_name, "Example data source")
  expect_identical(source$EDS$administrative_details$data_source_acronym, "EDS")
  optional <- c(
    source$EDS$administrative_details[-c(1, 2)],
    source$EDS$data_collection,
    source$EDS$omop_standardisation
  )
  expect_length(optional, 15)
  expect_true(all(vapply(optional, identical, logical(1), NA_character_)))
  expect_identical(newSapDataSource(source), source)

  sap <- createSap(study = createStudySap("example"), dataSources = source)
  expect_identical(sap$data_sources, source)
  other <- createSapDataSource("Another data source", "ADS")
  expect_named(c(source, other), c("ADS", "EDS"))
})

test_that("createSapDataSource maps all arguments to the upstream schema", {
  source <- createSapDataSource(
    dataSourceName = "Example data source",
    dataSourceAcronym = "EDS",
    dataSourceWebsite = "https://example.org",
    hmaEmaCatalogue = "https://catalogues.ema.europa.eu/data-source/example",
    mainReferences = c("Reference one", "Reference two"),
    geography = c("England", "Wales"),
    population = "Adults registered in participating practices",
    healthcareSettingTypeOfData = "Primary care electronic health records",
    dataCollectionProcess = "Captured during routine care",
    generalRepresentativeness = "Representative of participating practices",
    dataSourceCoding = "Read codes",
    sourceQualityControl = "Checked before release",
    linkage = "Linked to hospital records",
    mortality = "Linked to death registrations",
    sourceLimitations = "Hospital prescribing may be incomplete",
    omopQualityControl = "Checked using the Data Quality Dashboard",
    omopMapping = "Mapped to OMOP CDM v5.4"
  )

  expect_identical(source$EDS, list(
    administrative_details = list(
      data_source_name = "Example data source",
      data_source_acronym = "EDS",
      data_source_website = "https://example.org",
      hma_ema_catalogue = "https://catalogues.ema.europa.eu/data-source/example",
      main_references = "Reference one\nReference two"
    ),
    data_collection = list(
      geography = "England\nWales",
      population = "Adults registered in participating practices",
      healthcare_setting_type_of_data = "Primary care electronic health records",
      data_collection_process = "Captured during routine care",
      general_representativeness = "Representative of participating practices",
      data_source_coding = "Read codes",
      source_quality_control = "Checked before release",
      linkage = "Linked to hospital records",
      mortality = "Linked to death registrations",
      source_limitations = "Hospital prescribing may be incomplete"
    ),
    omop_standardisation = list(
      omop_mapping = "Mapped to OMOP CDM v5.4",
      omop_quality_control = "Checked using the Data Quality Dashboard"
    )
  ))
})

test_that("createSapDataSource validates required and optional arguments", {
  for (value in list(NULL, "", NA_character_, 123)) {
    expect_error(createSapDataSource(value, "EDS"), "must")
    expect_error(createSapDataSource("Example data source", value), "must")
  }
  optionalFields <- setdiff(names(formals(createSapDataSource)), c("dataSourceName", "dataSourceAcronym"))
  for (field in optionalFields) {
    args <- c(list(dataSourceName = "Example data source", dataSourceAcronym = "EDS"), setNames(list(123), field))
    expect_error(do.call(createSapDataSource, args), "must", info = field)
  }
  for (field in c("dataSourceName", "dataSourceAcronym", "dataSourceWebsite", "hmaEmaCatalogue")) {
    args <- list(dataSourceName = "Example data source", dataSourceAcronym = "EDS")
    args[field] <- list(c("One", "Two"))
    expect_error(do.call(createSapDataSource, args), "length = 1", info = field)
  }
})

test_that("section-like acronyms remain valid collection keys", {
  source <- createSapDataSource("Source", "administrative_details")
  expect_identical(newSapDataSource(source), source)
  expect_identical(newSapDataSource(unclass(source)), source)
  expect_identical(c(source), source)
})

test_that("c combines data-source collections and raw descriptions", {
  prepared <- newSapDataSource(list(sourceDescription("D"), sourceDescription("B")))
  original <- prepared
  single <- sourceDescription("C")
  multiple <- list(sourceDescription("E"), sourceDescription("A"))

  combined <- c(prepared = prepared, single = single, multiple = multiple)
  expect_s3_class(combined, "omop_sap_data_source")
  expect_named(combined, LETTERS[1:5])
  expect_identical(combined$B, prepared$B)
  expect_identical(combined$C, newSapDataSource(single)$C)
  expect_identical(combined$A$data_collection$geography, "England\nWales")
  expect_identical(combined$A$administrative_details$data_source_website, NA_character_)
  expect_identical(prepared, original)
  expect_identical(c(prepared), prepared)
  expect_no_error(capture_messages(print(combined)))
})

test_that("c rejects duplicate data-source acronyms across inputs", {
  prepared <- newSapDataSource(sourceDescription("A"))
  duplicate <- sourceDescription("A")

  expect_error(c(prepared, duplicate), "acronyms must be unique")
  expect_error(c(prepared, prepared), "acronyms must be unique")
  expect_error(c(first = prepared, second = duplicate), "acronyms must be unique")
})

test_that("c preserves empty data-source collections and validates raw inputs", {
  empty <- newSapDataSource(list())
  source <- newSapDataSource(sourceDescription("A"))

  expect_identical(c(empty), empty)
  expect_identical(c(empty, source), source)
  expect_identical(c(source, empty), source)
  expect_error(c(source, 1L), "not a list")
  incomplete <- sourceDescription("B")
  incomplete$data_collection <- NULL
  expect_error(c(source, incomplete), "Missing section")
})

test_that("data-source validation rejects malformed sections and fields", {
  expect_error(newSapDataSource(list(invalid = 1L)), "not a list")

  description <- sourceDescription("A")
  description$unexpected <- list()
  expect_error(newSapDataSource(description), "Unexpected section.*unexpected")
  description$unexpected <- NULL

  description$data_collection <- "invalid"
  expect_error(newSapDataSource(description), "data_collection.*must be a list")
  description$data_collection <- list(unexpected = "value")
  expect_error(newSapDataSource(description), "Unexpected field.*unexpected")
  description$data_collection <- list()

  description$administrative_details$data_source_name <- NULL
  expect_error(newSapDataSource(description), "Missing field.*data_source_name")
  description$administrative_details["data_source_name"] <- list(NULL)
  expect_error(newSapDataSource(description), "data_source_name.*must not be NULL")

  description <- sourceDescription("A")
  expect_error(newSapDataSource(c(description, list(data_collection = list()))), "Duplicated sections")
  description$administrative_details <- c(description$administrative_details, list(data_source_acronym = "B"))
  expect_error(newSapDataSource(description), "Duplicated fields")
})

test_that("required data-source names and acronyms reject missing or invalid text", {
  for (field in c("data_source_name", "data_source_acronym")) {
    for (value in list("", NA_character_, 123)) {
      description <- sourceDescription("A")
      description$administrative_details[[field]] <- value
      expect_error(newSapDataSource(description), "must", info = field)
    }
  }

  description <- sourceDescription("A")
  description$data_collection$geography <- NA_character_
  expect_identical(newSapDataSource(description)$A$data_collection$geography, NA_character_)
})

test_that("data-source printing describes both populated and empty collections", {
  withr::local_options(list(cli.num_colors = 1, cli.width = 80))
  empty <- newSapDataSource(list())
  output <- capture_messages(expect_invisible(print(empty)))
  expect_true(any(grepl("No Data Sources included in this study", output, fixed = TRUE)))

  source <- newSapDataSource(sourceDescription("A"))
  output <- capture_messages(expect_invisible(print(source)))
  expect_true(any(grepl("Data source A (A)", output, fixed = TRUE)))
})

test_that("data-source assignments store a single normalized description", {
  sources <- newSapDataSource(sourceDescription("A"))
  replacement <- sourceDescription("A")
  replacement$administrative_details$data_source_name <- "Updated source"
  sources$A <- replacement
  expect_identical(sources$A, newSapDataSource(replacement)$A)

  added <- newSapDataSource(sourceDescription("B"))
  sources[["B"]] <- added
  expect_identical(sources$B, added$B)
  expect_named(sources, c("A", "B"))
  expect_s3_class(sources, "omop_sap_data_source")
  expect_no_error(capture_messages(print(sources)))

  sources$A <- NULL
  expect_named(sources, "B")
  sources[["B"]] <- NULL
  expect_length(sources, 0)
  expect_s3_class(sources, "omop_sap_data_source")
})

test_that("invalid data-source assignments leave the original unchanged", {
  sources <- newSapDataSource(sourceDescription("A"))
  original <- sources
  expect_error(sources[[1]] <- sourceDescription("A"), "i")
  expect_error(sources$A <- list(), "Only one data source")
  expect_error(
    sources[["A"]] <- list(sourceDescription("A"), sourceDescription("B")),
    "Only one data source"
  )
  expect_error(sources$A <- sourceDescription("B"), "named B.*assigned to A")
  expect_error(sources["A"] <- list(sourceDescription("A")), "Use.*to edit individual data sources")
  expect_identical(sources, original)
})

test_that("nested edits stay validated and newly assigned sources are sorted", {
  sources <- createSapDataSource("Source B", "B")
  sources$A <- createSapDataSource("Source A", "A")
  expect_named(sources, c("A", "B"))
  expect_message(sources$A$data_collection$geography <- c("England", "Wales"), "collapsed")
  expect_identical(sources$A$data_collection$geography, "England\nWales")
  sources$A$data_collection$geography <- NULL
  expect_identical(sources$A$data_collection$geography, NA_character_)
  original <- sources
  expect_error(sources$A$administrative_details$data_source_acronym <- "B", "assigned to A")
  expect_error(sources$A$administrative_details$data_source_acronym <- c("A", "B"), "length = 1")
  expect_identical(sources, original)
})

sapWithDataSources <- function() {
  createSap(
    study = createStudySap("example"),
    dataSources = c(
      createSapDataSource("Data source B", "B", geography = "England"),
      createSapDataSource("Data source D", "D", geography = "Wales")
    )
  )
}

test_that("appendDataSource combines one or more sources without changing its inputs", {
  sap <- sapWithDataSources()
  original <- sap
  added <- c(createSapDataSource("Source C", "C"), createSapDataSource("Source A", "A"))
  originalAdded <- added

  updated <- appendDataSource(sap, added)
  expect_s3_class(updated, "omop_sap")
  expect_s3_class(updated$data_sources, "omop_sap_data_source")
  expect_named(updated$data_sources, LETTERS[1:4])
  expect_identical(updated$data_sources$B, sap$data_sources$B)
  expect_identical(updated$data_sources$D, sap$data_sources$D)
  expect_identical(updated$data_sources$A, added$A)
  expect_identical(updated$data_sources$C, added$C)
  expect_identical(updated$study, sap$study)
  expect_identical(sap, original)
  expect_identical(added, originalAdded)

  empty <- createSap(study = createStudySap("example"))
  single <- createSapDataSource("Source A", "A")
  expect_identical(appendDataSource(empty, single)$data_sources, single)
  expect_identical(appendDataSource(sap, newSapDataSource(list())), sap)
  expect_identical(appendDataSource(empty, newSapDataSource(list())), empty)
})

test_that("appendDataSource rejects duplicates and invalid inputs", {
  sap <- sapWithDataSources()
  original <- sap
  expect_error(appendDataSource(unclass(sap), sap$data_sources), "omop_sap")
  expect_error(appendDataSource(sap, unclass(sap$data_sources)), "omop_sap_data_source")
  expect_error(appendDataSource(sap, NULL), "omop_sap_data_source")
  expect_error(appendDataSource(sap, sap$data_sources), "acronyms must be unique")
  expect_error(
    appendDataSource(sap, createSapDataSource("Different source with duplicate acronym", "B")),
    "acronyms must be unique"
  )
  malformed <- structure(list(A = list()), class = c("omop_sap_data_source", "list"))
  expect_error(appendDataSource(sap, malformed), "Missing section")
  expect_identical(sap, original)
})

test_that("updateDataSource routes every field to the selected source", {
  sap <- sapWithDataSources()
  original <- sap
  fields <- c(
    dataSourceName = "administrative_details.data_source_name",
    dataSourceAcronym = "administrative_details.data_source_acronym",
    dataSourceWebsite = "administrative_details.data_source_website",
    hmaEmaCatalogue = "administrative_details.hma_ema_catalogue",
    mainReferences = "administrative_details.main_references",
    geography = "data_collection.geography",
    population = "data_collection.population",
    healthcareSettingTypeOfData = "data_collection.healthcare_setting_type_of_data",
    dataCollectionProcess = "data_collection.data_collection_process",
    generalRepresentativeness = "data_collection.general_representativeness",
    dataSourceCoding = "data_collection.data_source_coding",
    sourceQualityControl = "data_collection.source_quality_control",
    linkage = "data_collection.linkage",
    mortality = "data_collection.mortality",
    sourceLimitations = "data_collection.source_limitations",
    omopMapping = "omop_standardisation.omop_mapping",
    omopQualityControl = "omop_standardisation.omop_quality_control"
  )
  for (field in names(fields)) {
    updated <- updateDataSource(sap, "B", field, "Updated")
    acronym <- if (field == "dataSourceAcronym") "Updated" else "B"
    expected <- unlist(sap$data_sources$B)
    expected[fields[[field]]] <- "Updated"
    expect_identical(unlist(updated$data_sources[[acronym]]), expected, info = field)
    expect_identical(updated$data_sources$D, sap$data_sources$D, info = field)
    expect_identical(updated$study, sap$study, info = field)
    expect_s3_class(updated, "omop_sap")
    expect_s3_class(updated$data_sources, "omop_sap_data_source")
  }
  expect_identical(sap, original)
})

test_that("updateDataSource renames and sorts acronym keys", {
  sap <- sapWithDataSources()
  updated <- updateDataSource(sap, "D", "dataSourceAcronym", "A")
  expect_named(updated$data_sources, c("A", "B"))
  expect_identical(updated$data_sources$A$administrative_details$data_source_acronym, "A")
  expect_identical(updated$data_sources$A$administrative_details$data_source_name, "Data source D")
  expect_identical(updated$data_sources$B, sap$data_sources$B)
  expect_identical(updateDataSource(sap, "D", "dataSourceAcronym", "D"), sap)
})

test_that("updateDataSource normalizes vectors and clears optional fields", {
  sap <- sapWithDataSources()
  updated <- updateDataSource(sap, "B", "geography", c("England", "Scotland"))
  expect_identical(updated$data_sources$B$data_collection$geography, "England\nScotland")
  updated <- updateDataSource(sap, "B", "mainReferences", c("Reference one", "Reference two"))
  expect_identical(updated$data_sources$B$administrative_details$main_references, "Reference one\nReference two")
  for (value in list(NULL, NA_character_)) {
    updated <- updateDataSource(sap, "B", "geography", value)
    expect_identical(updated$data_sources$B$data_collection$geography, NA_character_)
  }
  updated <- updateDataSource(sap, "B", "geography", "")
  expect_identical(updated$data_sources$B$data_collection$geography, "")
  expect_identical(sap$data_sources$B$data_collection$geography, "England")
})

test_that("updateDataSource rejects invalid updates without changing the original", {
  sap <- sapWithDataSources()
  original <- sap
  expect_error(updateDataSource(unclass(sap), "B", "geography", "Scotland"), "omop_sap")
  for (acronym in list("unknown", c("B", "D"), NA_character_, NULL, 1)) {
    expect_error(updateDataSource(sap, acronym, "geography", "Scotland"))
  }
  for (field in list("unknown", "data_source_name", c("geography", "population"), NA_character_, NULL, 1)) {
    expect_error(updateDataSource(sap, "B", field, "Scotland"))
  }
  expect_error(updateDataSource(sap, "B", "dataSourceAcronym", "D"), "acronyms must be unique")
  for (field in c("dataSourceName", "dataSourceAcronym")) {
    for (value in list(NULL, NA_character_, "", 123)) {
      expect_error(updateDataSource(sap, "B", field, value), "must", info = field)
    }
  }
  expect_error(updateDataSource(sap, "B", "geography", 123), "must")
  expect_identical(sap, original)
})

test_that("removeDataSource removes one or several sources and preserves the collection class", {
  sap <- sapWithDataSources()
  original <- sap
  updated <- removeDataSource(sap, "B")
  expect_s3_class(updated, "omop_sap")
  expect_s3_class(updated$data_sources, "omop_sap_data_source")
  expect_named(updated$data_sources, "D")
  expect_identical(updated$data_sources$D, sap$data_sources$D)
  expect_identical(updated$study, sap$study)

  updated <- removeDataSource(sap, c("D", "B"))
  expect_identical(updated$data_sources, newSapDataSource(list()))
  expect_identical(sap, original)
})

test_that("removeDataSource reports unknown acronyms and continues removing known sources", {
  sap <- sapWithDataSources()
  expect_message(unchanged <- removeDataSource(sap, "unknown"), "unknown.*does not exist")
  expect_identical(unchanged, sap)
  expect_message(updated <- removeDataSource(sap, c("B", "unknown", "D")), "unknown.*does not exist")
  expect_identical(updated$data_sources, newSapDataSource(list()))
  expect_message(unchanged <- removeDataSource(updated, "B"), "B.*does not exist")
  expect_identical(unchanged, updated)
})

test_that("removeDataSource validates all inputs before removing sources", {
  sap <- sapWithDataSources()
  original <- sap
  expect_error(removeDataSource(unclass(sap), "B"), "omop_sap")
  for (acronym in list(NULL, character(), NA_character_, "", 123, c("B", NA_character_), c("B", ""))) {
    expect_error(removeDataSource(sap, acronym))
  }
  expect_identical(sap, original)
})

