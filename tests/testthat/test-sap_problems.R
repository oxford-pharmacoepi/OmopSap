test_that("a complete SAP has no problems", {
  sap <- createSap(
    createSapStudy("S1"),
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
      denominatorCohortName = c("population", "target"), outcomeCohortName = "cases"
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
    createSapStudy("S1"),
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
    createSapStudy("S1"),
    cohorts = c(
      createSapCohort("population", "denominator"),
      createSapCohort("cases", "concept", conceptSet = "diabetes")
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", denominatorCohortName = "population", outcomeCohortName = "cases"
    ),
    validation = "none"
  )

  expect_equal(nrow(checkSap(sap, validation = "none")), 0L)
  output <- capture_messages(problems <- checkSap(sap, validation = "silent"))
  expect_length(output, 0L)
  expect_equal(nrow(problems), 1L)
  expect_message(checkSap(sap), "Cohort cases.*undefined codelist.*diabetes")
  expect_warning(checkSap(sap, validation = "warning"), "undefined codelist.*diabetes")
  expect_error(checkSap(sap, validation = "error"), "undefined codelist.*diabetes")
})

test_that("constructors report references and editing checks are optional", {
  study <- createSapStudy("S1")
  cohorts <- c(
    createSapCohort("population", "denominator"),
    createSapCohort("cases", "concept", conceptSet = "diabetes")
  )
  analyses <- createSapAnalysis(
    "incidence", "incidence", denominatorCohortName = "population", outcomeCohortName = "cases"
  )
  expect_message(
    sap <- createSap(study, cohorts = cohorts, analyses = analyses),
    "undefined codelist.*diabetes"
  )
  expect_message(newSap(unclass(sap)), "undefined codelist.*diabetes")

  complete <- appendCodelist(sap, omopgenerics::newCodelist(list(diabetes = 201826L)))
  expect_equal(nrow(checkSap(complete, validation = "silent")), 0L)
  edited <- removeCodelist(complete, "diabetes")
  expect_equal(nrow(checkSap(edited, validation = "silent")), 1L)
  expect_error(removeCodelist(complete, "diabetes", validation = "error"), "diabetes")
  expect_error(updateCohort(edited, "cases", validation = "error"), "diabetes")
  expect_identical(complete$codelists$diabetes$content$concept_id, 201826L)
})

test_that("unused codelists, data sources and cohorts are reported together", {
  sap <- createSap(
    createSapStudy("S1"),
    dataSources = createSapDataSource("Example source", "EX"),
    codelists = omopgenerics::newCodelist(list(diabetes = 201826L)),
    cohorts = createSapCohort("population", "denominator"),
    validation = "none"
  )
  problems <- checkSap(sap, validation = "silent")

  expect_setequal(problems$message, c(
    "Codelist diabetes is not used.",
    "Data source EX is not used.",
    "Cohort population is not used."
  ))
  expect_equal(nrow(problems), 3L)
  expect_true(all(nzchar(problems$path)))
})

test_that("only analyses determine whether data sources are used", {
  sap <- createSap(
    createSapStudy("S1"),
    dataSources = c(
      createSapDataSource("First source", "FIRST"),
      createSapDataSource("Second source", "SECOND")
    ),
    dataSourceModifications = createSapDataSourceModification(
      "trim_observation_period", "SECOND", dateRange = as.Date(c(NA, NA))
    ),
    cohorts = createSapCohort("population", "denominator"),
    analyses = createSapAnalysis("incidence", "incidence", denominatorCohortName = "population"),
    validation = "none"
  )

  expect_equal(nrow(checkSap(sap, validation = "silent")), 0L)

  sap <- updateAnalysis(sap, "incidence", dataSourceName = "FIRST")
  problems <- checkSap(sap, validation = "silent")

  expect_identical(problems$message, "Data source SECOND is not used.")
})

test_that("cohort use follows analysis dependencies but codelist use includes all cohorts", {
  sap <- createSap(
    createSapStudy("S1"),
    codelists = omopgenerics::newCodelist(list(diabetes = 201826L, asthma = 317009L)),
    cohorts = c(
      createSapCohort("diabetes_cases", "concept", conceptSet = "diabetes"),
      createSapCohort("diabetes_population", "target_denominator", targetCohort = "diabetes_cases"),
      createSapCohort("asthma_cases", "concept", conceptSet = "asthma"),
      createSapCohort("asthma_population", "target_denominator", targetCohort = "asthma_cases")
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", denominatorCohortName = "diabetes_population"
    ),
    validation = "none"
  )
  problems <- checkSap(sap, validation = "silent")

  expect_setequal(problems$message, c(
    "Cohort asthma_cases is not used.",
    "Cohort asthma_population is not used."
  ))
  expect_equal(nrow(problems), 2L)
})

test_that("reference checks reject invalid public inputs", {
  sap <- createSap(createSapStudy("S1"), validation = "none")

  expect_error(checkSap(list()), "omop_sap")
  expect_error(checkSap(sap, validation = "unknown"), "validation")
  expect_error(createSap(sap$study, validation = TRUE), "validation")
})
