test_that("SAP construction combines current components", {
  study <- createSapStudy("S1", title = "Example study")
  cohorts <- c(
    createSapCohort("population", "denominator"),
    createSapCohort("cases", "concept", conceptSet = "codes")
  )
  sap <- createSap(
    study,
    dataSources = createSapDataSource("Example source", "EX"),
    codelists = omopgenerics::newCodelist(list(codes = 1L)),
    cohorts = cohorts,
    analyses = createSapAnalysis(
      "incidence", "incidence", denominatorCohortName = "population",
      outcomeCohortName = "cases"
    ),
    validation = "error"
  )

  expect_s3_class(sap, "omop_sap")
  expect_identical(sap$study, study)
  expect_named(sap$data_sources, "EX")
  expect_named(sap$codelists, "codes")
  expect_identical(sap$cohorts, cohorts)
  expect_named(sap$analyses, "incidence")
  expect_identical(sapSchemaVersion(sap), currentSapSchemaVersion())
})

test_that("empty SAP collections have their public component classes", {
  sap <- createSap(createSapStudy("S1"), validation = "none")

  expect_s3_class(sap$data_sources, "omop_sap_data_source")
  expect_s3_class(sap$codelists, "omop_sap_codelist")
  expect_s3_class(sap$cohorts, "omop_sap_cohort")
  expect_s3_class(sap$analyses, "omop_sap_analysis")
  expect_s3_class(sap$data_source_modifications, "omop_sap_data_source_modification")
  collections <- sap[c("data_sources", "codelists", "cohorts", "analyses", "data_source_modifications")]
  expect_true(all(lengths(collections) == 0L))
})

test_that("newSap accepts raw components and supplies document metadata", {
  input <- unclass(createSap(createSapStudy("S1"), validation = "none"))
  input$study <- unclass(input$study)
  input$generated_at <- NULL
  input$sap_schema_version <- NULL
  sap <- newSap(input, validation = "none")

  expect_s3_class(sap$study, "omop_sap_study")
  expect_identical(sap$sap_schema_version, currentSapSchemaVersion())
  expect_type(sap$generated_at, "character")
  expect_length(sap$generated_at, 1L)

  input$generated_at <- "2026-01-01T12:00:00+0000"
  expect_identical(newSap(input, validation = "none")$generated_at, input$generated_at)
})

test_that("SAP constructors reject missing or unexpected components", {
  input <- unclass(createSap(createSapStudy("S1"), validation = "none"))
  expect_error(createSap(123, validation = "none"), "list")
  expect_error(newSap(input[names(input) != "study"]), "study")
  expect_error(newSap(c(input, list(unexpected = list()))), "unexpected")
  expect_error(newSap(c(input, list(study = input$study))), "[Dd]uplicat")
})

test_that("SAP assignment uses the public component constructors", {
  sap <- createSap(createSapStudy("S1"), validation = "none")
  sap$study <- createSapStudy("S2")
  sap[["codelists"]] <- omopgenerics::newCodelist(list(codes = 1L))

  expect_identical(sap$study$study_id, "S2")
  expect_identical(sap$codelists$codes$content$concept_id, 1L)
  expect_error(sap$unexpected <- list(), "does not exist")
  expect_error(sap$study <- 123, "list")
  expect_error(sap["study"] <- list(createSapStudy("S3")), "Use")
  expect_identical(sap$study$study_id, "S2")
})

test_that("printing a SAP shows its components and returns it invisibly", {
  sap <- createSap(
    createSapStudy("S1", title = "Example study"),
    cohorts = createSapCohort("population", "denominator"),
    validation = "none"
  )
  messages <- capture_messages(printed <- expect_invisible(print(sap)))

  expect_match(paste(messages, collapse = "\n"), "Example study")
  expect_match(paste(messages, collapse = "\n"), "population")
  expect_identical(printed, sap)
})
