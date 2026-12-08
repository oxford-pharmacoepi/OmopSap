source(system.file("app", "R", "schema_fields.R", package = "OmopSap"), local = TRUE)
source(system.file("app", "R", "editor.R", package = "OmopSap"), local = TRUE)

test_that("study and source fields can be edited without losing values", {
  sap <- createSap(
    createSapStudy("study1", title = "Study", authors = "Author"),
    dataSources = createSapDataSource("Example", "EX", geography = "UK"),
    validation = "none"
  )
  study <- editorItem(sap, "study")
  expect_identical(study$title, "Study")
  study$title <- "Updated study"
  sap <- editorSave(sap, "study", NULL, NULL, NULL, study)
  expect_identical(sap$study$title, "Updated study")
  expect_identical(sap$study$authors, "Author")

  source <- editorItem(sap, "source", "EX")
  expect_identical(source$data_source_name, "Example")
  expect_identical(source$geography, "UK")
  expect_true(is.na(source$population))
  source$geography <- "France"
  sap <- editorSave(sap, "source", "EX", NULL, NULL, source)
  expect_identical(sap$data_sources$EX$data_collection$geography, "France")
  expect_true(is.na(sap$data_sources$EX$data_collection$population))
  sap <- editorRemove(sap, "source", "EX")
  expect_length(sap$data_sources, 0)
})

test_that("typed components can be added, edited and removed", {
  sap <- createSap(createSapStudy("study1"), validation = "none")
  sap <- editorSave(sap, "cohort", NULL, "population", "denominator", list())
  sap <- editorSave(sap, "cohort", NULL, "cases", "death", list())
  sap <- editorSave(sap, "inclusion", NULL, NULL, "require_age", list(age_range = c(18, 65)), "population")
  inclusion <- editorItem(sap, "inclusion", "1", "population")
  expect_identical(inclusion$age_range, c(18, 65))
  inclusion$age_range <- c(20, 70)
  sap <- editorSave(sap, "inclusion", "1", NULL, "require_age", inclusion[names(inclusion) != "inclusion_type"], "population")
  expect_identical(sap$cohorts$population$inclusions[[1]]$age_range, c(20, 70))

  sap <- editorSave(sap, "analysis", NULL, "incidence", "incidence", list(
    denominator_cohort_name = "population", outcome_cohort_name = "cases"
  ))
  analysis <- editorItem(sap, "analysis", "incidence")
  sap <- editorSave(sap, "analysis", "incidence", "incidence", "incidence", analysis[names(analysis) != "analysis_type"])
  expect_identical(sap$analyses$incidence$outcome_cohort_name, "cases")
  expect_null(sap$analyses$incidence$censor_cohort_name)

  sap <- editorSave(sap, "modification", NULL, NULL, "filter_type", list(table = "drug_exposure", type_concept_id = 32817L))
  modification <- editorItem(sap, "modification", "1")
  sap <- editorSave(sap, "modification", "1", NULL, "filter_type", modification[names(modification) != "data_source_modification_type"])
  expect_identical(sap$data_source_modifications[[1]]$type_concept_id, 32817L)
  sap <- editorRemove(sap, "modification", "1")
  sap <- editorRemove(sap, "analysis", "incidence")
  sap <- editorRemove(sap, "inclusion", "1", "population")
  sap <- editorRemove(sap, "cohort", "cases")
  expect_length(sap$data_source_modifications, 0)
  expect_length(sap$analyses, 0)
  expect_length(sap$cohorts$population$inclusions, 0)
  expect_false("cases" %in% names(sap$cohorts))
})

test_that("editor values preserve optional blanks when editing", {
  fields <- dplyr::tibble(
    argument = c("population", "geography"), type = c("text", "text"),
    default = c(NA_character_, NA_character_), required = c(FALSE, FALSE)
  )
  input <- list(field_population = "", field_geography = "")
  values <- editorValues(fields, input, list(population = "", geography = NA_character_))
  expect_identical(values$population, "")
  expect_identical(values$geography, NA_character_)
  expect_identical(editorValues(fields, input)$population, NA_character_)
})

test_that("required cohort selections give a clear message when empty", {
  fields <- editorFields("analysis", "period_prevalence", "0.1.0") |>
    dplyr::filter(.data$argument %in% c("denominator_cohort_name", "outcome_cohort_name"))
  input <- list(field_denominator_cohort_name = character(), field_outcome_cohort_name = character())
  expect_error(editorValues(fields, input),
               "Denominator cohort name: select at least one cohort. Add a cohort first")
  input$field_denominator_cohort_name <- "population"
  values <- editorValues(fields, input)
  expect_identical(values$denominator_cohort_name, "population")
  expect_null(values$outcome_cohort_name)
})

test_that("renaming sources and cohorts updates schema references", {
  sap <- createSap(
    createSapStudy("study1"),
    dataSources = createSapDataSource("Example", "EX"),
    dataSourceModifications = createSapDataSourceModification(
      "filter_type", dataSourceName = "EX", table = "drug_exposure", typeConceptId = 32817L
    ),
    cohorts = c(
      createSapCohort("population", "denominator"),
      createSapCohort("target", "target_denominator", targetCohort = "population"),
      createSapCohort("cases", "death")
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", dataSourceName = "EX",
      denominatorCohortName = "population", outcomeCohortName = "cases"
    ),
    validation = "none"
  )
  source <- editorItem(sap, "source", "EX")
  source$data_source_acronym <- "NEW"
  sap <- editorSave(sap, "source", "EX", NULL, NULL, source)
  expect_identical(sap$data_source_modifications[[1]]$data_source_name, "NEW")
  expect_identical(sap$analyses$incidence$data_source_name, "NEW")
  expect_identical(sap$data_source_modifications[[1]]$type_concept_id, 32817L)

  cohort <- editorItem(sap, "cohort", "population")
  sap <- editorSave(sap, "cohort", "population", "people", "denominator", cohort[names(cohort) != "cohort_type"])
  expect_identical(sap$cohorts$target$base_cohort$target_cohort, "people")
  expect_identical(sap$analyses$incidence$denominator_cohort_name, "people")
  expect_identical(sap$analyses$incidence$outcome_cohort_name, "cases")
  expect_null(sap$analyses$incidence$censor_cohort_name)
})

test_that("duplicating components keeps their contents and ordered positions", {
  sap <- createSap(
    createSapStudy("study1"),
    dataSources = createSapDataSource("Example", "EX"),
    dataSourceModifications = c(
      createSapDataSourceModification("filter_type", table = "drug_exposure", typeConceptId = 32817L),
      createSapDataSourceModification("trim_observation_period", dateRange = c("2020-01-01", "2021-01-01"))
    ),
    codelists = omopgenerics::newCodelist(list(example = 1L)),
    cohorts = createSapCohort("population", "denominator", inclusions = c(
      createSapCohortInclusion("require_age", ageRange = c(18, 65)),
      createSapCohortInclusion("require_sex", sex = "Female")
    )),
    analyses = createSapAnalysis("incidence", "incidence", denominatorCohortName = "population"),
    validation = "none"
  )
  sap <- editorDuplicate(sap, "source", "EX")
  expect_identical(sap$data_sources$EX_copy$data_collection, sap$data_sources$EX$data_collection)
  sap <- editorDuplicate(sap, "source", "EX")
  expect_true("EX_copy_2" %in% names(sap$data_sources))
  sap <- editorDuplicate(sap, "modification", "1")
  expect_identical(sap$data_source_modifications[[2]], sap$data_source_modifications[[1]])
  expect_identical(sap$data_source_modifications[[3]]$data_source_modification_type, "trim_observation_period")
  sap <- editorDuplicate(sap, "inclusion", "1", "population")
  expect_identical(sap$cohorts$population$inclusions[[2]], sap$cohorts$population$inclusions[[1]])
  expect_identical(sap$cohorts$population$inclusions[[3]]$inclusion_type, "require_sex")
  sap <- editorDuplicate(sap, "cohort", "population")
  expect_identical(sap$cohorts$population_copy, sap$cohorts$population)
  sap <- editorDuplicate(sap, "analysis", "incidence")
  expect_identical(sap$analyses$incidence_copy, sap$analyses$incidence)
  sap <- editorDuplicate(sap, "codelist", "example")
  expect_identical(sap$codelists$example_copy, sap$codelists$example)
})
