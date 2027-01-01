test_that("analysis constructors support the available types and their defaults", {
  incidence <- createSapAnalysis(
    "incidence", "incidence", denominatorCohortName = c("adults", "children"),
    outcomeCohortName = "cases"
  )
  expect_s3_class(incidence, "omop_sap_analysis")
  expect_identical(incidence$incidence$denominator_cohort_name, c("adults", "children"))
  expect_identical(incidence$incidence$data_source_name, character())
  expect_identical(incidence$incidence$outcome_cohort_name, "cases")
  expect_true(incidence$incidence$complete_database_intervals)
  expect_false(incidence$incidence$repeated_events)
  expect_identical(incidence$incidence$strata, list())

  point <- createSapAnalysis(
    "point", "point_prevalence", denominatorCohortName = "population",
    outcomeCohortName = "cases", timePoint = "start"
  )
  expect_identical(point$point$time_point, "start")
  period <- createSapAnalysis(
    "period", "period_prevalence", denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )
  expect_identical(period$period$level, "person")
  expect_false(period$period$full_contribution)

  survival <- createSapAnalysis(
    "survival", "single_event_survival", targetCohortName = "population", outcomeCohortName = "deaths"
  )
  expect_identical(survival$survival$outcome_date_variable, "cohort_start_date")
  expect_identical(survival$survival$event_gap, 30L)
  competing <- createSapAnalysis(
    "competing", "competing_risk_survival", targetCohortName = "population",
    outcomeCohortName = c("stroke", "heart_attack"), competingOutcomeCohortName = "deaths",
    censorOnDate = as.Date("2025-12-31"), followUpDays = Inf
  )
  expect_identical(competing$competing$outcome_cohort_name, c("stroke", "heart_attack"))
  expect_identical(competing$competing$censor_on_date, as.Date("2025-12-31"))
  expect_identical(competing$competing$follow_up_days, Inf)
})

test_that("analysis collections combine, print and edit by unique name", {
  incidence <- createSapAnalysis(
    "incidence", "incidence", denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )
  prevalence <- newSapAnalysis(list(prevalence = list(
    analysisType = "point_prevalence", denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )))
  analyses <- c(prevalence, incidence)
  expect_named(analyses, c("incidence", "prevalence"))
  expect_match(paste(capture_messages(print(analyses)), collapse = "\n"), "prevalence")
  expect_error(c(incidence, incidence), "unique")

  analyses$incidence <- createSapAnalysis(
    "incidence", "incidence", denominatorCohortName = "population",
    outcomeCohortName = "cases", interval = "years"
  )
  expect_identical(analyses$incidence$interval, "years")
  analyses[["prevalence"]] <- NULL
  expect_named(analyses, "incidence")
})

test_that("analysis CRUD preserves shared inputs when the type changes", {
  sap <- createSap(
    createSapStudy("EUPAS00000000"),
    dataSources = createSapDataSource("Example data", "ED"),
    cohorts = createSapCohort("population", "denominator"),
    analyses = createSapAnalysis(
      "rate", "incidence", dataSourceName = "ED", denominatorCohortName = "population",
      outcomeCohortName = "cases"
    ),
    validation = "none"
  )
  sap <- updateAnalysis(sap, "rate", interval = "years", repeatedEvents = TRUE)
  expect_true(sap$analyses$rate$repeated_events)
  expect_identical(sap$analyses$rate$interval, "years")

  sap <- updateAnalysis(
    sap, "rate", analysisType = "point_prevalence", denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )
  expect_identical(sap$analyses$rate$data_source_name, "ED")
  expect_false("repeated_events" %in% names(sap$analyses$rate))
  expect_identical(sap$analyses$rate$time_point, "start")
  another <- createSapAnalysis(
    "another", "period_prevalence", denominatorCohortName = "population",
    outcomeCohortName = "cases"
  )
  sap <- appendAnalysis(sap, another)
  expect_named(sap$analyses, c("another", "rate"))
  expect_error(appendAnalysis(sap, another), "unique")
  sap <- removeAnalysis(sap, "another")
  expect_named(sap$analyses, "rate")
  expect_message(unchanged <- removeAnalysis(sap, "another"), "do not exist")
  expect_identical(unchanged, sap)
  expect_error(updateAnalysis(sap, "another", interval = "years"), "analysisName")
})

test_that("analysis constructors validate required parameters and choices", {
  expect_error(createSapAnalysis("rate", "incidence"), "denominatorCohortName")
  expect_error(createSapAnalysis("", "incidence", denominatorCohortName = "population"), "analysisName")
  expect_error(createSapAnalysis(
    "rate", "incidence", denominatorCohortName = character(), outcomeCohortName = "cases"
  ), "denominatorCohortName")
  expect_error(createSapAnalysis("rate", "incidence", denominatorCohortName = "population",
                                outcomeCohortName = "cases", interval = "decades"), "interval")
  expect_error(createSapAnalysis("point", "point_prevalence", denominatorCohortName = "population",
                                outcomeCohortName = "cases", timePoint = "midpoint"), "timePoint")
  expect_error(createSapAnalysis("period", "period_prevalence", denominatorCohortName = "population",
                                outcomeCohortName = "cases", level = "episode"), "level")
  expect_error(createSapAnalysis(
    "survival", "single_event_survival", targetCohortName = "population", outcomeCohortName = "death",
    censorOnDate = "01/02/2024"
  ), "censorOnDate")
})
