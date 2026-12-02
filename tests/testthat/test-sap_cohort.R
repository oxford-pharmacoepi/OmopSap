test_that("cohort constructors apply defaults and accept parameter overrides", {
  population <- createSapCohort("population", "denominator")
  expect_s3_class(population, "omop_sap_cohort")
  expect_identical(population$population$base_cohort$cohort_date_range, as.Date(c(NA, NA)))
  expect_identical(population$population$base_cohort$time_at_risk, c(0, Inf))
  expect_identical(population$population$base_cohort$age_group, list(c(0, 150)))
  expect_identical(population$population$base_cohort$sex, "Both")
  expect_identical(population$population$base_cohort$days_prior_observation, 0)
  expect_true(population$population$base_cohort$requirement_interactions)
  expect_length(population$population$inclusions, 0)

  target <- createSapCohort("target", "target_denominator", targetCohort = "population")
  expect_identical(target$target$base_cohort$target_cohort, "population")
  expect_false(target$target$base_cohort$requirements_at_entry)

  cases <- createSapCohort("cases", "concept", conceptSet = "diabetes", overlap = "extend")
  expect_identical(cases$cases$base_cohort$concept_set, "diabetes")
  expect_identical(cases$cases$base_cohort$exit, "event_end_date")
  expect_identical(cases$cases$base_cohort$overlap, "extend")
  expect_false(cases$cases$base_cohort$use_records_before_observation)

  deaths <- newSapCohort(list(deaths = list(base_cohort = list(cohortType = "death"))))
  expect_identical(deaths, createSapCohort("deaths", "death"))
})

test_that("cohort collections combine, print and edit by unique name", {
  population <- createSapCohort("population", "denominator")
  deaths <- createSapCohort("deaths", "death")
  cohorts <- c(population, deaths)
  expect_named(cohorts, c("deaths", "population"))
  expect_match(paste(capture_messages(print(cohorts)), collapse = "\n"), "population")
  expect_error(c(population, population), "unique")

  cohorts$population <- createSapCohort("population", "denominator", daysPriorObservation = 365)
  expect_identical(cohorts$population$base_cohort$days_prior_observation, 365)
  cohorts[["deaths"]] <- NULL
  expect_named(cohorts, "population")
})

test_that("cohort CRUD retains inclusions and resets parameters when the type changes", {
  inclusions <- createSapCohortInclusion("require_sex", sex = "Female")
  sap <- createSap(
    createSapStudy("EUPAS00000000"),
    cohorts = createSapCohort("population", "denominator", inclusions = inclusions),
    validation = "none"
  )
  sap <- sap |>
    appendCohort(createSapCohort("deaths", "death")) |>
    updateCohort("population", daysPriorObservation = 365)
  expect_named(sap$cohorts, c("deaths", "population"))
  expect_identical(sap$cohorts$population$base_cohort$days_prior_observation, 365)
  expect_identical(sap$cohorts$population$inclusions, inclusions)
  expect_error(appendCohort(sap, createSapCohort("deaths", "death")), "unique")

  sap <- updateCohort(sap, "population", cohortType = "death")
  expect_identical(sap$cohorts$population$base_cohort, list(cohort_type = "death"))
  expect_identical(sap$cohorts$population$inclusions, inclusions)
  sap <- removeCohort(sap, "deaths")
  expect_named(sap$cohorts, "population")
  expect_message(unchanged <- removeCohort(sap, "deaths"), "do not exist")
  expect_identical(unchanged, sap)
  expect_error(updateCohort(sap, "deaths", cohortType = "death"), "cohortName")
})

test_that("cohort constructors reject invalid public parameters", {
  expect_error(createSapCohort("", "death"), "cohortName")
  expect_error(createSapCohort("cases", "unknown"), "cohort_type")
  expect_error(createSapCohort("cases", "concept"), "conceptSet")
  expect_error(createSapCohort("population", "denominator", ageGroup = list(c(65, 18))), "age_group")
  expect_error(createSapCohort("population", "denominator", daysPriorObservation = -1), "days_prior_observation")
  expect_error(createSapCohort("population", "denominator", sex = "female"), "sex")
  expect_error(createSapCohort("cases", "concept", conceptSet = c("diabetes", "asthma")), "concept_set")
  expect_error(createSapCohort(
    "population", "denominator", cohortDateRange = c("2024-01-01", "2024-02-30")
  ), "cohort_date_range")
})
