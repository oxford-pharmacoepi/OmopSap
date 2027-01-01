test_that("minimal SAP files use the study identifier and version", {
  directory <- withr::local_tempdir()
  sap <- createSap(createSapStudy("EUPAS123", version = "1.2.3"))

  expect_invisible(file <- exportSap(sap, path = directory))

  expect_identical(file, file.path(directory, "sap_EUPAS123_1-2-3.json"))
  expect_true(file.exists(file))
  imported <- importSap(file)
  expect_identical(imported, sap)
})

test_that("files preserve codelist types, columns, missing values, and empty tables", {
  details <- dplyr::tibble(
    concept_id = c(1L, 2L), concept_name = c("Diabetes", NA_character_),
    valid_start_date = as.Date(c("2024-02-29", NA)),
    valid_end_date = as.Date(c(NA, "2026-12-31")),
    excluded = c(TRUE, NA), descendants = c(FALSE, TRUE), mapped = c(NA, FALSE),
    notes = c("A quoted \"note\"\nwith a new line", NA_character_)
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
  expect_identical(imported, sap)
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
        timeAtRisk = c(0, Inf), ageGroup = list(c(0L, 17L), c(18L, 150L)),
        daysPriorObservation = 365L
      ),
      createSapCohort(
        "target_population", "target_denominator", targetCohort = "cases",
        timeAtRisk = c(0L, 365L), requirementsAtEntry = TRUE
      ),
      createSapCohort(
        "cases", "concept", conceptSet = "diabetes",
        inclusions = c(
          createSapCohortInclusion("require_age", ageRange = c(18L, 65L)),
          createSapCohortInclusion("require_sex", sex = "Female")
        )
      ),
      createSapCohort("death", "death")
    ),
    analyses = c(
      createSapAnalysis(
        "incidence", "incidence", dataSourceName = c("A", "B"),
        denominatorCohortName = c("population", "target_population"),
        outcomeCohortName = c("cases", "death"), censorCohortName = "death",
        interval = "months", washout = 365L, repeatedEvents = TRUE,
        completeDatabaseIntervals = FALSE, strata = list("sex", c("sex", "age_group"))
      ),
      createSapAnalysis(
        "point", "point_prevalence", denominatorCohortName = "population",
        outcomeCohortName = "cases", interval = "quarters", timePoint = "middle",
        includeOverallStrata = FALSE
      ),
      createSapAnalysis(
        "period", "period_prevalence", denominatorCohortName = "population",
        outcomeCohortName = "cases", interval = "years", fullContribution = TRUE,
        level = "record"
      ),
      createSapAnalysis(
        "survival", "single_event_survival", targetCohortName = "population",
        outcomeCohortName = "cases", censorOnDate = as.Date("2026-12-31"),
        followUpDays = Inf, eventGap = 30L, estimateGap = 1L, outcomeWashout = 365L,
        restrictedMeanFollowUp = 365L, minimumSurvivalDays = 1L, censorOnCohortExit = TRUE
      ),
      createSapAnalysis(
        "competing", "competing_risk_survival", targetCohortName = "population",
        outcomeCohortName = "cases", competingOutcomeCohortName = "death",
        competingOutcomeWashout = 365L, weight = "weight", followUpDays = 365L
      )
    )
  )

  expect_identical(importSap(exportSap(sap, path = withr::local_tempdir())), sap)
})

test_that("UTF-8 text and author vectors survive files", {
  purrr::walk(list(character(), "Martí Català", c("Martí Català", "Zoë Example")), \(authors) {
    sap <- createSap(createSapStudy("S1", title = "Étude", authors = authors))

    imported <- importSap(exportSap(sap, path = withr::local_tempdir()))
    expect_identical(imported, sap)
  })
})

test_that("fractional numeric parameters keep their exact precision", {
  sap <- createSap(
    createSapStudy("S1"),
    cohorts = createSapCohort("population", "denominator", timeAtRisk = c(0, 365 + 1 / 3))
  )

  expect_identical(importSap(exportSap(sap, path = withr::local_tempdir())), sap)
})

test_that("unused parameter labels are removed before a file round trip", {
  sap <- createSap(
    createSapStudy("S1", authors = c(lead = "Alice", analyst = "Ben")),
    cohorts = createSapCohort(
      "population", "denominator", timeAtRisk = c(start = 0L, end = 365L),
      ageGroup = list(adults = c(from = 18L, to = 65L))
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", denominatorCohortName = "population",
      outcomeCohortName = "cases",
      strata = list(demographics = c(first = "sex", second = "age_group"))
    )
  )

  expect_null(names(sap$study$authors))
  expect_null(names(sap$cohorts$population$base_cohort$time_at_risk))
  expect_null(names(sap$cohorts$population$base_cohort$age_group))
  expect_null(names(sap$analyses$incidence$strata))
  expect_identical(importSap(exportSap(sap, path = withr::local_tempdir())), sap)
})

test_that("date bounds and timestamp offsets survive unchanged", {
  bounds <- list(
    as.Date(c(NA, NA)), as.Date(c("1960-01-01", NA)),
    as.Date(c(NA, "2024-02-29")), as.Date(c("2020-01-01", "2024-02-29"))
  )
  purrr::walk(bounds, \(dates) {
    sap <- createSap(
      createSapStudy("S1"),
      cohorts = createSapCohort("population", "denominator", cohortDateRange = dates),
      dataSourceModifications = createSapDataSourceModification("trim_observation_period", dateRange = dates)
    )
    purrr::walk(c("2024-02-29T12:34:56+0000", "2024-02-29T12:34:56+0545", "2024-02-29T12:34:56-0330"), \(timestamp) {
      sap$generated_at <- timestamp
      expect_identical(importSap(exportSap(sap, path = withr::local_tempdir())), sap)
    })
  })
})

test_that("invalid imported dates cannot become missing or open dates", {
  directory <- withr::local_tempdir()
  sap <- createSap(
    createSapStudy("S1"),
    codelists = omopgenerics::newCodelistWithDetails(list(codes = dplyr::tibble(
      concept_id = c(1L, 2L), valid_end_date = as.Date(c("2024-01-01", "2024-02-29"))
    ))),
    cohorts = c(createSapCohort("population", "denominator"), createSapCohort("death", "death")),
    dataSourceModifications = createSapDataSourceModification(
      "trim_observation_period", dateRange = c("2020-01-01", "2024-02-29")
    ),
    analyses = createSapAnalysis(
      "survival", "single_event_survival", targetCohortName = "population",
      outcomeCohortName = "death", censorOnDate = as.Date("2024-02-29")
    )
  )
  original <- jsonlite::read_json(exportSap(sap, path = directory))
  file <- file.path(directory, "edited.json")

  purrr::walk(c("2024-02-30", "2024-01-01junk", "01/02/2024"), \(date) {
    edited <- original
    edited$cohorts$population$base_cohort$cohort_date_range[[2]] <- date
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "cohort_date_range")

    edited <- original
    edited$data_source_modifications[[1]]$date_range[[2]] <- date
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "dateRange")

    edited <- original
    edited$analyses$survival$censor_on_date <- date
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "censorOnDate")

    edited <- original
    edited$codelists$codes$content$rows[[2]]$valid_end_date <- date
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "valid_end_date")
  })

  purrr::walk(c("2024-02-30T12:00:00+0000", "2024-02-29T24:01:00+0000", "2024-02-29T12:00:00+1260"), \(timestamp) {
    edited <- original
    edited$generated_at <- timestamp
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "generated_at")
  })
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
