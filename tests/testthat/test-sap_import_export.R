test_that("minimal SAP files use the study identifier and version", {
  directory <- withr::local_tempdir()
  sap <- createSap(createSapStudy("EUPAS123", version = "1.2.3"))

  expect_invisible(file <- exportSap(sap, path = directory))

  expect_identical(file, file.path(directory, "sap_EUPAS123_1-2-3.json"))
  expect_true(file.exists(file))
  imported <- importSap(file)
  expect_identical(imported, sap)
})

test_that("JSON remains the default and can be selected explicitly", {
  directory <- withr::local_tempdir()
  sap <- createSap(createSapStudy("S1", version = "1.2.3"))

  defaultFile <- exportSap(sap, path = directory)
  defaultJson <- readLines(defaultFile, warn = FALSE)
  explicitFile <- exportSap(sap, path = directory, type = "json")

  expect_identical(explicitFile, defaultFile)
  expect_identical(readLines(explicitFile, warn = FALSE), defaultJson)
  expect_identical(importSap(explicitFile), sap)
  expect_error(exportSap(sap, path = directory, type = "pdf"))
})

test_that("Markdown exports contain rendered SAP values", {
  skip_if_not_installed("knitr")
  sap <- createSap(createSapStudy("S1", version = "1.2.3", title = "Study for export"))
  directory <- withr::local_tempdir()
  withr::local_dir(withr::local_tempdir())

  file <- exportSap(sap, path = directory, type = "md")
  content <- paste(readLines(file, warn = FALSE), collapse = "\n")
  expect_identical(file, file.path(directory, "sap_S1_1-2-3.md"))
  expect_match(content, "Study for export", fixed = TRUE)
  expect_match(content, sap$sap_schema_version, fixed = TRUE)
  expect_false(grepl("```{r", content, fixed = TRUE))
})

test_that("HTML and Word report a missing Pandoc", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("rmarkdown")
  local_mocked_bindings(ensurePandoc = \(quiet = FALSE) FALSE)
  sap <- createSap(createSapStudy("S1"))
  directory <- withr::local_tempdir()

  expect_true(file.exists(exportSap(sap, path = directory, type = "md")))
  purrr::walk(c("html", "docx"), \(type) {
    expect_error(exportSap(sap, path = directory, type = type), "Pandoc")
  })
})

test_that("HTML and Word exports contain SAP values and use the requested extension", {
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("knitr")
  withr::local_envvar(c(RSTUDIO_PANDOC = Sys.getenv("RSTUDIO_PANDOC", unset = NA_character_)))
  skip_if_not(OmopSap:::ensurePandoc(quiet = TRUE), "Pandoc is not available")
  directory <- withr::local_tempdir()
  withr::local_dir(withr::local_tempdir())
  sap <- createSap(
    createSapStudy("S1", version = "1.2.3", title = "Study for export"),
    cohorts = createSapCohort(
      "cases", "concept", conceptSet = "diabetes",
      inclusions = c(
        createSapCohortInclusion("require_age", ageRange = c(18L, 65L)),
        createSapCohortInclusion("require_sex", sex = "Female")
      )
    ),
    codelists = omopgenerics::newCodelist(list(diabetes = 1L))
  )

  purrr::walk(c("html", "docx"), \(type) {
    file <- exportSap(sap, path = directory, type = type)
    expect_identical(file, file.path(directory, paste0("sap_S1_1-2-3.", type)))
    expect_true(file.exists(file))
    if (type == "docx") {
      xml <- unzip(file, files = "word/document.xml", exdir = withr::local_tempdir())
      content <- paste(readLines(xml, warn = FALSE), collapse = "\n")
    } else {
      content <- paste(readLines(file, warn = FALSE), collapse = "\n")
    }
    expect_match(content, "Study for export", fixed = TRUE)
    expect_match(content, "diabetes", fixed = TRUE)
    expect_match(content, "require_age", fixed = TRUE)
    expect_match(content, "require_sex", fixed = TRUE)
    expect_lt(regexpr("require_age", content, fixed = TRUE)[[1]],
              regexpr("require_sex", content, fixed = TRUE)[[1]])
    expect_match(content, sap$sap_schema_version, fixed = TRUE)
  })
})

test_that("document exports preserve multiline text and escape markup", {
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("knitr")
  withr::local_envvar(c(RSTUDIO_PANDOC = Sys.getenv("RSTUDIO_PANDOC", unset = NA_character_)))
  skip_if_not(OmopSap:::ensurePandoc(quiet = TRUE), "Pandoc is not available")
  directory <- withr::local_tempdir()
  sap <- createSap(
    createSapStudy("S1", title = "First line | detail\nSecond line"),
    cohorts = createSapCohort("<script>alert('cohort')</script>", "death"),
    codelists = omopgenerics::newCodelistWithDetails(list(codes = dplyr::tibble(
      concept_id = 1L, concept_name = "Code | detail\nAnother line"
    )))
  )

  purrr::walk(c("md", "html", "docx"), \(type) {
    file <- exportSap(sap, path = directory, type = type)
    if (type == "docx") {
      file <- unzip(file, files = "word/document.xml", exdir = withr::local_tempdir())
    }
    content <- paste(readLines(file, warn = FALSE), collapse = "\n")
    purrr::walk(c("First line", "detail", "Second line", "Code", "Another line"), \(value) {
      expect_match(content, value, fixed = TRUE)
    })
    expect_false(grepl("<script>alert('cohort')</script>", content, fixed = TRUE))
    expect_match(content, "cohort", fixed = TRUE)
    if (type == "md") {
      expect_match(content, "First line &#124; detail<br />Second line", fixed = TRUE)
      expect_match(content, "Code &#124; detail<br />Another line", fixed = TRUE)
    } else {
      pattern <- if (type == "html") "(?s)<td[^>]*>.*?</td>" else "(?s)<w:tc>.*?</w:tc>"
      cells <- regmatches(content, gregexpr(pattern, content, perl = TRUE))[[1]]
      expect_true(any(grepl("First line", cells, fixed = TRUE) & grepl("Second line", cells, fixed = TRUE)))
      expect_true(any(grepl("Code", cells, fixed = TRUE) & grepl("Another line", cells, fixed = TRUE)))
    }
  })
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
    expect_error(importSap(file), "date_range")

    edited <- original
    edited$analyses$survival$censor_on_date <- date
    jsonlite::write_json(edited, file, auto_unbox = TRUE, null = "null")
    expect_error(importSap(file), "censor_on_date")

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
