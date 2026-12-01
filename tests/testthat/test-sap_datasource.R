sourceDescription <- function(acronym) {
  list(
    administrative_details = list(
      data_source_name = paste("Data source", acronym),
      data_source_acronym = acronym
    ),
    data_collection = list(geography = "England"),
    omop_standardisation = list()
  )
}

sapWithDataSources <- function() {
  createSap(
    study = createStudySap("S1"),
    dataSources = c(
      createSapDataSource("Data source B", "B", geography = "England"),
      createSapDataSource("Data source D", "D", geography = "Wales")
    ),
    validation = "none"
  )
}

test_that("data source constructors name sources by acronym and fill optional fields", {
  source <- createSapDataSource("Example data source", "EDS")
  expect_s3_class(source, "omop_sap_data_source")
  expect_named(source, "EDS")
  expect_identical(source$EDS$administrative_details$data_source_name, "Example data source")
  expect_identical(source$EDS$administrative_details$data_source_website, NA_character_)
  expect_identical(source$EDS$data_collection$geography, NA_character_)
  expect_identical(source$EDS$omop_standardisation$omop_mapping, NA_character_)

  description <- sourceDescription("A")
  expect_identical(
    newSapDataSource(description),
    createSapDataSource("Data source A", "A", geography = "England")
  )
  expect_named(newSapDataSource(list(sourceDescription("B"), description)), c("A", "B"))
  expect_length(newSapDataSource(list()), 0)
})

test_that("data source descriptions accept text in each section", {
  expect_message(
    source <- createSapDataSource(
      "Example data source", "EDS", dataSourceWebsite = "https://example.org",
      mainReferences = c("Reference one", "Reference two"),
      geography = "England", population = "Adults registered in participating practices",
      omopMapping = "Mapped to OMOP CDM v5.4", omopQualityControl = "Data Quality Dashboard"
    ),
    "main_references.*collapsed"
  )
  expect_identical(source$EDS$administrative_details$data_source_website, "https://example.org")
  expect_identical(source$EDS$administrative_details$main_references, "Reference one\nReference two")
  expect_identical(source$EDS$data_collection$population, "Adults registered in participating practices")
  expect_identical(source$EDS$omop_standardisation$omop_mapping, "Mapped to OMOP CDM v5.4")
  expect_identical(source$EDS$omop_standardisation$omop_quality_control, "Data Quality Dashboard")
})

test_that("data source constructors reject invalid required fields and unknown sections", {
  expect_error(createSapDataSource("", "EDS"), "data_source_name")
  expect_error(createSapDataSource("Example data source", NA_character_), "data_source_acronym")
  expect_error(createSapDataSource("Example data source", "EDS", geography = 123), "geography")
  expect_error(
    createSapDataSource("Example data source", "EDS", dataSourceWebsite = c("one", "two")),
    "length = 1"
  )
  description <- sourceDescription("A")
  description$data_collection <- NULL
  expect_error(newSapDataSource(description), "Missing section")
  description <- sourceDescription("A")
  description$data_collection$unknown <- "value"
  expect_error(newSapDataSource(description), "Unexpected field.*unknown")
})

test_that("combining data sources sorts acronyms and rejects duplicates", {
  sources <- c(
    createSapDataSource("Data source B", "B"),
    createSapDataSource("Data source A", "A")
  )
  expect_named(sources, c("A", "B"))
  expect_identical(c(newSapDataSource(list()), sources), sources)
  expect_error(c(sources, createSapDataSource("Another source A", "A")), "acronyms must be unique")
})

test_that("data source assignments validate replacements and allow removal", {
  sources <- createSapDataSource("Data source B", "B")
  sources$A <- createSapDataSource("Data source A", "A")
  expect_named(sources, c("A", "B"))
  sources[["A"]] <- createSapDataSource("Updated source A", "A")
  expect_identical(sources$A$administrative_details$data_source_name, "Updated source A")
  expect_error(sources$A <- createSapDataSource("Source C", "C"), "named C.*assigned to A")
  expect_error(sources["A"] <- list(sourceDescription("A")), "Use.*to edit individual data sources")

  expect_message(sources$A$data_collection$geography <- c("England", "Wales"), "collapsed")
  expect_identical(sources$A$data_collection$geography, "England\nWales")
  sources$A <- NULL
  expect_named(sources, "B")
  expect_s3_class(sources, "omop_sap_data_source")
})

test_that("appendDataSource combines sources without changing its inputs", {
  sap <- sapWithDataSources()
  added <- createSapDataSource("Source A", "A")
  updated <- appendDataSource(sap, added)
  expect_named(updated$data_sources, c("A", "B", "D"))
  expect_identical(updated$data_sources$A, added$A)
  expect_identical(updated$data_sources$B, sap$data_sources$B)
  expect_named(sap$data_sources, c("B", "D"))
  expect_identical(appendDataSource(sap, newSapDataSource(list())), sap)

  expect_error(appendDataSource(sap, added$A), "omop_sap_data_source")
  expect_error(appendDataSource(sap, sap$data_sources), "acronyms must be unique")
})

test_that("updateDataSource changes fields and can rename an acronym", {
  sap <- sapWithDataSources()
  updated <- sap |>
    updateDataSource("B", "dataSourceWebsite", "https://example.org") |>
    updateDataSource("B", "geography", "Scotland") |>
    updateDataSource("B", "omopMapping", "Mapped to OMOP CDM v5.4") |>
    updateDataSource("D", "dataSourceAcronym", "A")

  expect_identical(updated$data_sources$B$administrative_details$data_source_website, "https://example.org")
  expect_identical(updated$data_sources$B$data_collection$geography, "Scotland")
  expect_identical(updated$data_sources$B$omop_standardisation$omop_mapping, "Mapped to OMOP CDM v5.4")
  expect_named(updated$data_sources, c("A", "B"))
  expect_identical(updated$data_sources$A$administrative_details$data_source_acronym, "A")
  expect_identical(updated$data_sources$A$administrative_details$data_source_name, "Data source D")
  expect_named(sap$data_sources, c("B", "D"))
  expect_identical(sap$data_sources$B$data_collection$geography, "England")
})

test_that("updateDataSource collapses text vectors and clears optional fields", {
  sap <- sapWithDataSources()
  expect_message(
    updated <- updateDataSource(sap, "B", "geography", c("England", "Scotland")),
    "collapsed"
  )
  expect_identical(updated$data_sources$B$data_collection$geography, "England\nScotland")
  updated <- updateDataSource(updated, "B", "geography", NULL)
  expect_identical(updated$data_sources$B$data_collection$geography, NA_character_)
})

test_that("updateDataSource rejects unknown targets, invalid fields and duplicate acronyms", {
  sap <- sapWithDataSources()
  expect_error(updateDataSource(sap, "unknown", "geography", "Scotland"), "dataSourceName")
  expect_error(updateDataSource(sap, "B", "unknown", "Scotland"), "dataSourceField")
  expect_error(updateDataSource(sap, "B", "dataSourceAcronym", "D"), "acronyms must be unique")
  expect_error(updateDataSource(sap, "B", "dataSourceName", NULL), "data_source_name")
})

test_that("removeDataSource removes selected sources and reports unknown acronyms", {
  sap <- sapWithDataSources()
  updated <- removeDataSource(sap, "B")
  expect_named(updated$data_sources, "D")
  expect_identical(updated$data_sources$D, sap$data_sources$D)
  expect_named(sap$data_sources, c("B", "D"))
  expect_message(updated <- removeDataSource(sap, c("D", "unknown", "B")), "unknown.*does not exist")
  expect_identical(updated$data_sources, newSapDataSource(list()))
  expect_error(removeDataSource(sap, character()), "at least one acronym")
})

test_that("printing data sources shows their names and empty collections", {
  source <- createSapDataSource("Example data source", "EDS")
  output <- capture_messages(printed <- expect_invisible(print(source)))
  expect_identical(printed, source)
  expect_match(paste(output, collapse = "\n"), "Example data source (EDS)", fixed = TRUE)
  output <- capture_messages(print(newSapDataSource(list())))
  expect_match(paste(output, collapse = "\n"), "No Data Sources", fixed = TRUE)
})
