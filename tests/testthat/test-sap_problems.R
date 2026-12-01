test_that("a complete SAP has no missing references", {
  sap <- createSap(
    createStudySap("S1"),
    dataSources = createSapDataSource("Example source", "EX"),
    dataSourceModifications = createSapDataSourceModification(
      "trim_observation_period", "EX", dateRange = as.Date(c(NA, NA))
    ),
    codelists = omopgenerics::newCodelist(list(diabetes = 201826L)),
    cohorts = c(
      createSapCohort("population", "denominator"),
      createSapCohort("cases", "concept", conceptSet = "diabetes"),
      createSapCohort("target", "target_denominator", targetCohort = "population")
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", dataSourceName = "EX",
      denominatorCohortName = c("population", "target")
    ),
    validation = "none"
  )
  result <- withVisible(checkSap(sap, validation = "silent"))

  expect_false(result$visible)
  expect_s3_class(result$value, "tbl_df")
  expect_named(result$value, c("path", "message"))
  expect_equal(nrow(result$value), 0L)
})

test_that("missing sources, codelists and cohorts are reported together", {
  sap <- createSap(
    createStudySap("S1"),
    dataSourceModifications = createSapDataSourceModification(
      "trim_observation_period", "missing_source", dateRange = as.Date(c(NA, NA))
    ),
    cohorts = c(
      createSapCohort("cases", "concept", conceptSet = "missing_codes"),
      createSapCohort("target", "target_denominator", targetCohort = "missing_target")
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", dataSourceName = "missing_analysis_source",
      denominatorCohortName = "target", outcomeCohortName = c("cases", "missing_outcome")
    ),
    validation = "none"
  )
  problems <- checkSap(sap, validation = "silent")

  expect_equal(nrow(problems), 5L)
  expect_true(all(nzchar(problems$path)))
  expect_match(paste(problems$message, collapse = "\n"), "Cohort cases.*codelist.*missing_codes")
  expect_match(paste(problems$message, collapse = "\n"), "missing_source")
  expect_match(paste(problems$message, collapse = "\n"), "missing_target")
  expect_match(paste(problems$message, collapse = "\n"), "missing_analysis_source")
  expect_match(paste(problems$message, collapse = "\n"), "missing_outcome.*outcomeCohortName")
})

test_that("reference checking honours every reporting mode", {
  sap <- createSap(
    createStudySap("S1"),
    cohorts = createSapCohort("cases", "concept", conceptSet = "diabetes"),
    validation = "none"
  )

  expect_equal(nrow(checkSap(sap, validation = "none")), 0L)
  output <- capture_messages(problems <- checkSap(sap, validation = "silent"))
  expect_length(output, 0L)
  expect_equal(nrow(problems), 1L)
  expect_message(checkSap(sap), "Cohort cases.*undefined codelist.*diabetes")
  expect_warning(checkSap(sap, validation = "warning"), "undefined codelist.*diabetes")
  expect_error(checkSap(sap, validation = "error"), "undefined codelist.*diabetes")
  expect_identical(validateSap(sap, validation = "silent"), sap)
  expect_message(validated <- validateSap(sap), "undefined codelist.*diabetes")
  expect_identical(validated, sap)
})

test_that("constructors report references and editing checks are optional", {
  study <- createStudySap("S1")
  cohorts <- createSapCohort("cases", "concept", conceptSet = "diabetes")
  expect_message(sap <- createSap(study, cohorts = cohorts), "undefined codelist.*diabetes")
  expect_message(newSap(unclass(sap)), "undefined codelist.*diabetes")

  complete <- appendCodelist(sap, omopgenerics::newCodelist(list(diabetes = 201826L)))
  expect_equal(nrow(checkSap(complete, validation = "silent")), 0L)
  edited <- removeCodelist(complete, "diabetes")
  expect_equal(nrow(checkSap(edited, validation = "silent")), 1L)
  expect_error(removeCodelist(complete, "diabetes", validation = "error"), "diabetes")
  expect_error(updateCohort(edited, "cases", validation = "error"), "diabetes")
  expect_identical(complete$codelists$diabetes$content$concept_id, 201826L)
})

test_that("reference checks reject invalid public inputs", {
  sap <- createSap(createStudySap("S1"), validation = "none")

  expect_error(checkSap(list()), "omop_sap")
  expect_error(validateSap(list()), "omop_sap")
  expect_error(checkSap(sap, validation = "unknown"), "validation")
  expect_error(createSap(sap$study, validation = TRUE), "validation")
})
