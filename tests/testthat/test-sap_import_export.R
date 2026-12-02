test_that("minimal SAP files use the study identifier and version", {
  directory <- withr::local_tempdir()
  sap <- createSap(createSapStudy("EUPAS123", version = "1.2.3"))

  expect_invisible(file <- exportSap(sap, path = directory))

  expect_identical(file, file.path(directory, "sap_EUPAS123_1-2-3.json"))
  expect_true(file.exists(file))
  imported <- importSap(file)
  expect_s3_class(imported, "omop_sap")
  expect_identical(imported$study, sap$study)
  expect_identical(sapSchemaVersion(imported), sapSchemaVersion(sap))
  expect_length(imported$data_sources, 0)
  expect_length(imported$codelists, 0)
  expect_length(imported$data_source_modifications, 0)
  expect_length(imported$cohorts, 0)
  expect_s3_class(imported$cohorts, "omop_sap_cohort")
  expect_length(imported$analyses, 0)
  expect_s3_class(imported$analyses, "omop_sap_analysis")
})

test_that("files preserve codelist types, columns, missing values, and empty tables", {
  details <- dplyr::tibble(
    concept_id = c(1L, 2L), concept_name = c("Diabetes", NA_character_),
    valid_start_date = as.Date(c("2026-01-01", NA)),
    valid_end_date = as.Date(c(NA, "2026-12-31")),
    excluded = c(TRUE, NA), descendants = c(FALSE, TRUE), mapped = c(NA, FALSE),
    notes = c("A clinical note", NA_character_)
  )
  flags <- dplyr::tibble(
    concept_id = 3L, excluded = FALSE, descendants = TRUE, mapped = FALSE
  )
  sap <- createSap(
    createSapStudy("S1"),
    codelists = list(
      omopgenerics::newCodelist(list(codes = c(1L, 2L), empty_codes = integer())),
      omopgenerics::newCodelistWithDetails(list(details = details, empty_details = details[0, ])),
      omopgenerics::newConceptSetExpression(list(expression = flags, empty_expression = flags[0, ]))
    )
  )

  imported <- importSap(exportSap(sap, path = withr::local_tempdir()))
  expect_identical(imported$codelists, sap$codelists)
})

test_that("files preserve ordered steps and typed cohort and analysis parameters", {
  sap <- createSap(
    createSapStudy("S1"),
    dataSources = c(
      createSapDataSource("First source", "A"), createSapDataSource("Second source", "B")
    ),
    dataSourceModifications = c(
      createSapDataSourceModification(
        "trim_observation_period", dateRange = as.Date(c(NA, NA))
      ),
      createSapDataSourceModification(
        "filter_type", dataSourceName = c("A", "B"),
        table = c("condition_occurrence", "drug_exposure"), typeConceptId = c(32817L, 32818L)
      )
    ),
    codelists = omopgenerics::newCodelist(list(diabetes = 1L)),
    cohorts = c(
      createSapCohort(
        "population", "denominator", cohortDateRange = as.Date(c("2020-01-01", NA)),
        timeAtRisk = c(0, Inf), ageGroup = list(c(0, 17), c(18, 150))
      ),
      createSapCohort(
        "cases", "concept", conceptSet = "diabetes",
        inclusions = c(
          createSapCohortInclusion("require_age", ageRange = c(18, 65)),
          createSapCohortInclusion("require_sex", sex = "Female")
        )
      ),
      createSapCohort("death", "death")
    ),
    analyses = c(
      createSapAnalysis(
        "incidence", "incidence", dataSourceName = c("A", "B"),
        denominatorCohortName = "population", outcomeCohortName = c("cases", "death"),
        strata = list("sex", c("sex", "age_group"))
      ),
      createSapAnalysis(
        "survival", "single_event_survival", targetCohortName = "population",
        outcomeCohortName = "cases", censorOnDate = as.Date("2026-12-31"), followUpDays = Inf
      )
    )
  )

  expect_identical(importSap(exportSap(sap, path = withr::local_tempdir())), sap)
})

test_that("UTF-8 text and author vectors survive files", {
  for (authors in list(character(), "Martí Català", c("Martí Català", "Zoë Example"))) {
    sap <- createSap(createSapStudy("S1", title = "Étude", authors = authors))

    imported <- importSap(exportSap(sap, path = withr::local_tempdir()))
    expect_identical(imported$study, sap$study)
  }
})

test_that("export creates missing directories and replaces an existing file", {
  directory <- file.path(withr::local_tempdir(), "new", "nested")
  sap <- createSap(createSapStudy("S1", title = "Original"))

  expect_message(file <- exportSap(sap, path = directory), "Directory does not exist")
  expect_identical(importSap(file)$study, sap$study)

  updated <- updateStudy(sap, "title", "Revised")
  expect_identical(exportSap(updated, path = directory), file)
  expect_identical(importSap(file)$study, updated$study)
})

test_that("import and export can report incomplete SAP references", {
  sap <- createSap(
    createSapStudy("S1"),
    cohorts = createSapCohort("cases", "concept", conceptSet = "diabetes"),
    validation = "none"
  )
  directory <- withr::local_tempdir()
  file <- exportSap(sap, path = directory)

  expect_message(imported <- importSap(file), "undefined codelist.*diabetes")
  expect_identical(imported$cohorts, sap$cohorts)
  expect_identical(importSap(file, validation = "none")$cohorts, sap$cohorts)
  expect_error(importSap(file, validation = "error"), "undefined codelist.*diabetes")
  expect_error(exportSap(sap, path = directory, validation = "error"), "undefined codelist.*diabetes")
})

test_that("import and export reject invalid file and directory arguments", {
  directory <- withr::local_tempdir()
  file <- file.path(directory, "invalid.json")
  writeLines("not JSON", file)
  sap <- createSap(createSapStudy("S1"))

  expect_error(importSap(file))
  expect_error(importSap(file.path(directory, "missing.json")), "[Ff]ile.*exist")
  expect_error(importSap(directory), "[Ff]ile")
  expect_error(importSap(1), "character")
  expect_error(exportSap(list(), path = directory), "omop_sap")
  expect_error(exportSap(sap, path = 1), "character")
  expect_message(expect_error(exportSap(sap, path = file), "Directory"), "Directory")
})
