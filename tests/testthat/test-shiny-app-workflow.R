sortableIds <- function(html) {
  matches <- regmatches(html, gregexpr("data-rank-id=\"[^\"]+\"", html))[[1]]
  sub("\"$", "", sub("^data-rank-id=\"", "", matches))
}

test_that("the app edits, saves and reloads a plan", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("sortable")
  appDir <- system.file("app", package = "OmopSap")
  app <- new.env(parent = globalenv())
  purrr::walk(list.files(file.path(appDir, "R"), full.names = TRUE), \(file) {
    sys.source(file, envir = app)
  })
  sys.source(file.path(appDir, "app.R"), envir = app)
  outputDir <- withr::local_tempdir()
  withr::local_options(OmopSap.output_dir = outputDir)
  codesDir <- withr::local_tempdir()
  first <- omopgenerics::exportCodelist(
    omopgenerics::newCodelist(list(example = c(1L, 2L))), codesDir, type = "csv"
  )[[1]]
  replacement <- omopgenerics::exportCodelist(
    omopgenerics::newCodelist(list(other = 3L)), codesDir, type = "csv"
  )[[1]]

  suppressWarnings(shiny::testServer(app$server, {
    session$setInputs(study_edit = 1)
    session$setInputs(
      field_study_id = "S1", field_title = "Study title", field_authors = "Alice\nBob",
      field_version = "1.0.0", field_description = "Description", editor_save = 1
    )
    expect_identical(sap()$study$study_id, "S1")
    expect_identical(sap()$study$authors, c("Alice", "Bob"))

    session$setInputs(codelist_add = 1)
    session$setInputs(codelist_file = list(name = basename(first), datapath = first,
                                           size = file.info(first)$size, type = "text/csv"),
                      codelist_import = 1)
    expect_identical(sap()$codelists$example$content$concept_id, c(1L, 2L))
    session$setInputs(codelist_selected = "example", codelist_edit = 1)
    session$setInputs(codelist_file = list(name = basename(replacement), datapath = replacement,
                                           size = file.info(replacement)$size, type = "text/csv"),
                      codelist_import = 2)
    expect_identical(sap()$codelists$example$content$concept_id, 3L)

    session$setInputs(cohort_add = 1)
    session$setInputs(
      editor_type = "denominator", editor_name = "population",
      field_cohort_date_range = "NA, NA", field_time_at_risk = "0, Inf",
      field_age_group = "0, 150", field_sex = "Both", field_days_prior_observation = "0",
      field_requirement_interactions = TRUE, editor_save = 2
    )
    expect_true("population" %in% names(sap()$cohorts))

    session$setInputs(cohort_selected = "population", inclusion_add = 1)
    session$setInputs(
      editor_type = "require_age", field_age_range = "18, 65",
      field_index_date = "cohort_start_date", field_at_first = FALSE, editor_save = 3
    )
    expect_equal(sap()$cohorts$population$inclusions[[1]]$age_range, c(18, 65))
    session$setInputs(inclusion_add = 2)
    session$setInputs(editor_type = "require_sex", field_sex = "Female", editor_save = 4)
    session$setInputs(inclusion_selected = "2")
    ids <- sortableIds(output$inclusion_items$html)
    session$setInputs(inclusion_order = rev(ids))
    expect_identical(sap()$cohorts$population$inclusions[[1]]$inclusion_type, "require_sex")
    expect_identical(sap()$cohorts$population$inclusions[[2]]$inclusion_type, "require_age")

    session$setInputs(cohort_add = 2)
    session$setInputs(editor_type = "death", editor_name = "deaths", editor_save = 5)
    session$setInputs(cohort_selected = "population")
    session$setInputs(analysis_add = 1)
    session$setInputs(
      editor_type = "incidence", editor_name = "incidence", field_data_source_name = character(),
      field_denominator_cohort_name = "population", field_outcome_cohort_name = character(),
      field_censor_cohort_name = character(), field_interval = "",
      field_complete_database_intervals = TRUE, field_washout = "", field_repeated_events = FALSE,
      field_strata = "", field_include_overall_strata = TRUE, editor_save = 6
    )
    expect_identical(sap()$analyses$incidence$denominator_cohort_name, "population")
    expect_match(output$cohort_items$html, '<option value="population" selected>')

    session$setInputs(save = 1)
    session$setInputs(save_folder = outputDir, save_confirm = 1)
    path <- workingFile()
    expect_true(file.exists(path))
    saved <- OmopSap::importSap(path, validation = "none")
    expect_identical(saved, sap())

    session$setInputs(analysis_selected = "incidence", analysis_remove = 1)
    expect_true("incidence" %in% names(sap()$analyses))
    expect_identical(pendingRemoval()$key, "incidence")
    session$setInputs(confirm_remove = 1)
    expect_false("incidence" %in% names(sap()$analyses))

    session$setInputs(load = list(name = basename(path), datapath = path, size = file.info(path)$size,
                                  type = "application/json"))
    expect_identical(sap(), saved)
  }))
})

test_that("multiple codelist files are detected and uploaded together", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("sortable")
  appDir <- system.file("app", package = "OmopSap")
  app <- new.env(parent = globalenv())
  purrr::walk(list.files(file.path(appDir, "R"), full.names = TRUE), \(file) {
    sys.source(file, envir = app)
  })
  sys.source(file.path(appDir, "app.R"), envir = app)
  withr::local_options(OmopSap.output_dir = withr::local_tempdir())
  codesDir <- withr::local_tempdir()

  files <- c(
    omopgenerics::exportCodelist(
      omopgenerics::newCodelist(list(plain_csv = 1L)), codesDir, type = "csv"
    ),
    omopgenerics::exportCodelistWithDetails(
      omopgenerics::newCodelistWithDetails(list(details_csv = dplyr::tibble(
        concept_id = 2L, concept_name = "Two", concept_code = "00123"
      ))), codesDir, type = "csv"
    ),
    omopgenerics::exportConceptSetExpression(
      omopgenerics::newConceptSetExpression(list(expression_csv = dplyr::tibble(
        concept_id = 3L, concept_name = "Three", excluded = FALSE, descendants = TRUE, mapped = FALSE
      ))), codesDir, type = "csv"
    ),
    omopgenerics::exportCodelist(
      omopgenerics::newCodelist(list(plain_json = 4L)), codesDir, type = "json"
    ),
    omopgenerics::exportCodelistWithDetails(
      omopgenerics::newCodelistWithDetails(list(details_json = dplyr::tibble(
        concept_id = 5L, concept_name = "Five"
      ))), codesDir, type = "json"
    ),
    omopgenerics::exportConceptSetExpression(
      omopgenerics::newConceptSetExpression(list(expression_json = dplyr::tibble(
        concept_id = 6L, concept_name = "Six", excluded = TRUE, descendants = FALSE, mapped = FALSE
      ))), codesDir, type = "json"
    ),
    omopgenerics::exportConceptSetExpression(
      omopgenerics::newConceptSetExpression(list(ambiguous_json = dplyr::tibble(
        concept_id = 7L, excluded = FALSE, descendants = FALSE, mapped = FALSE
      ))), codesDir, type = "json"
    ),
    omopgenerics::exportConceptSetExpression(
      omopgenerics::newConceptSetExpression(list(empty_flags_csv = dplyr::tibble(
        concept_id = 9L, excluded = FALSE, descendants = FALSE, mapped = FALSE
      ))), codesDir, type = "csv"
    )
  ) |> unname()
  expressionJson <- gsub('"CONCEPT_NAME": ""', '"CONCEPT_NAME": "Six"',
                         readLines(files[[6]]), fixed = TRUE)
  writeLines(expressionJson, files[[6]])
  upload <- function(paths) {
    dplyr::tibble(
      name = basename(paths), datapath = paths, size = file.info(paths)$size,
      type = ifelse(tools::file_ext(paths) == "csv", "text/csv", "application/json")
    )
  }
  invalid <- file.path(codesDir, "invalid.json")
  writeLines("not json", invalid)
  invalidId <- file.path(codesDir, "invalid_id.csv")
  writeLines(c("concept_id", "1.5"), invalidId)
  invalidFlag <- file.path(codesDir, "invalid_flag.json")
  writeLines(gsub('"isExcluded": true', '"isExcluded": 2',
                  readLines(files[[6]]), fixed = TRUE), invalidFlag)
  fresh <- omopgenerics::exportCodelist(
    omopgenerics::newCodelist(list(fresh = 8L)), codesDir, type = "csv"
  )[[1]]
  anotherDir <- withr::local_tempdir()
  duplicate <- file.path(anotherDir, basename(fresh))
  file.copy(fresh, duplicate)

  suppressWarnings(shiny::testServer(app$server, {
    session$setInputs(codelist_add = 1, codelist_file = upload(files), codelist_import = 1)
    expect_setequal(names(sap()$codelists), tools::file_path_sans_ext(basename(files)))
    expect_identical(sap()$codelists$plain_csv$type, "codelist")
    expect_identical(sap()$codelists$details_csv$type, "codelist_with_details")
    expect_identical(sap()$codelists$expression_csv$type, "concept_set_expression")
    expect_identical(sap()$codelists$plain_json$type, "codelist")
    expect_identical(sap()$codelists$details_json$type, "codelist_with_details")
    expect_identical(sap()$codelists$expression_json$type, "concept_set_expression")
    expect_identical(sap()$codelists$ambiguous_json$type, "codelist")
    expect_identical(sap()$codelists$empty_flags_csv$type, "concept_set_expression")
    expect_identical(sap()$codelists$details_csv$content$concept_code, "00123")
    expect_identical(sap()$codelists$details_json$content$concept_name, "Five")
    expect_identical(sap()$codelists$expression_csv$content$concept_name, "Three")
    expect_identical(sap()$codelists$expression_json$content$concept_name, "Six")
    expect_true(sap()$codelists$expression_json$content$excluded)

    before <- sap()
    session$setInputs(codelist_add = 2, codelist_file = upload(c(fresh, invalid)),
                      codelist_import = 2)
    expect_identical(sap(), before)
    session$setInputs(codelist_file = upload(c(fresh, duplicate)), codelist_import = 3)
    expect_identical(sap(), before)
    session$setInputs(codelist_file = upload(c(fresh, files[[1]])), codelist_import = 4)
    expect_identical(sap(), before)
    session$setInputs(codelist_file = upload(c(fresh, invalidId)), codelist_import = 5)
    expect_identical(sap(), before)
    session$setInputs(codelist_file = upload(c(fresh, invalidFlag)), codelist_import = 6)
    expect_identical(sap(), before)

    session$setInputs(codelist_selected = "expression_json", codelist_edit = 1)
    session$setInputs(codelist_file = upload(files[1:2]), codelist_import = 7)
    expect_identical(sap(), before)
    session$setInputs(codelist_file = upload(files[[1]]), codelist_import = 8)
    expect_identical(sap()$codelists$expression_json$type, "codelist")
    expect_identical(sap()$codelists$expression_json$content$concept_id, 1L)
    expect_identical(sap()$codelists$details_json, before$codelists$details_json)
  }))
})

test_that("inclusion criteria stay with their cohort when edited and reordered", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("sortable")
  appDir <- system.file("app", package = "OmopSap")
  app <- new.env(parent = globalenv())
  purrr::walk(list.files(file.path(appDir, "R"), full.names = TRUE), \(file) {
    sys.source(file, envir = app)
  })
  sys.source(file.path(appDir, "app.R"), envir = app)
  withr::local_options(OmopSap.output_dir = withr::local_tempdir())

  suppressWarnings(shiny::testServer(app$server, {
    session$setInputs(cohort_add = 1)
    session$setInputs(editor_type = "death", editor_name = "first", editor_save = 1)
    session$setInputs(cohort_add = 2)
    session$setInputs(editor_type = "death", editor_name = "second", editor_save = 2)

    session$setInputs(cohort_selected = "first", inclusion_add = 1)
    session$setInputs(
      editor_type = "require_age", field_age_range = "18, 65",
      field_index_date = "cohort_start_date", field_at_first = FALSE, editor_save = 3
    )
    session$setInputs(inclusion_add = 2)
    session$setInputs(editor_type = "require_sex", field_sex = "Female", editor_save = 4)
    expect_identical(sap()$cohorts$first$inclusions[[1]]$age_range, c(18, 65))
    expect_length(sap()$cohorts$second$inclusions, 0)
    expect_match(output$cohort_summary$html, "first")
    expect_match(output$inclusion_items$html, "Require age")
    expect_match(output$inclusion_items$html, "Require sex")
    expect_match(output$inclusion_items$html, "18")
    expect_match(output$inclusion_items$html, "65")
    expect_match(output$inclusion_items$html, "Female")

    session$setInputs(inclusion_selected = "1", inclusion_duplicate = 1)
    expect_identical(sap()$cohorts$first$inclusions[[2]], sap()$cohorts$first$inclusions[[1]])
    session$setInputs(inclusion_selected = "2", inclusion_edit = 1)
    session$setInputs(
      editor_type = "require_age", field_age_range = "20, 70",
      field_index_date = "cohort_start_date", field_at_first = FALSE, editor_save = 5
    )
    session$setInputs(inclusion_selected = "3")
    ids <- sortableIds(output$inclusion_items$html)
    session$setInputs(inclusion_order = ids[c(1, 3, 2)])
    expect_identical(
      purrr::map_chr(sap()$cohorts$first$inclusions, "inclusion_type"),
      c("require_age", "require_sex", "require_age")
    )
    expect_identical(sap()$cohorts$first$inclusions[[3]]$age_range, c(20, 70))
    session$setInputs(inclusion_selected = "1")
    ids <- sortableIds(output$inclusion_items$html)
    session$setInputs(inclusion_order = ids[c(2, 1, 3)])
    expect_identical(
      purrr::map_chr(sap()$cohorts$first$inclusions, "inclusion_type"),
      c("require_sex", "require_age", "require_age")
    )
    session$setInputs(inclusion_selected = "2", inclusion_remove = 1)
    expect_length(sap()$cohorts$first$inclusions, 3)
    session$setInputs(confirm_remove = 1)
    expect_length(sap()$cohorts$first$inclusions, 2)
    expect_identical(sap()$cohorts$first$inclusions[[2]]$age_range, c(20, 70))
    expect_lt(
      regexpr("Require sex", output$inclusion_items$html)[[1]],
      regexpr("Require age", output$inclusion_items$html)[[1]]
    )

    first <- sap()$cohorts$first$inclusions
    session$setInputs(cohort_selected = "second", inclusion_add = 3)
    session$setInputs(editor_type = "require_sex", field_sex = "Male", editor_save = 6)
    expect_identical(sap()$cohorts$second$inclusions[[1]]$sex, "Male")
    expect_identical(sap()$cohorts$first$inclusions, first)
    expect_match(output$cohort_summary$html, "second")
    expect_match(output$inclusion_items$html, "Male")
    expect_no_match(output$inclusion_items$html, "Female")
    expect_match(output$inclusion_items$html, 'value="1" checked="checked"')
    session$setInputs(cohort_selected = "first")
    expect_identical(sap()$cohorts$first$inclusions, first)
    expect_match(output$cohort_summary$html, "first")
    expect_match(output$inclusion_items$html, "Female")
    expect_match(output$inclusion_items$html, "20")
    expect_match(output$inclusion_items$html, "70")
    expect_no_match(output$inclusion_items$html, "Male")
    expect_match(output$inclusion_items$html, 'value="1" checked="checked"')

    session$setInputs(inclusion_selected = "1")
    session$setInputs(cohort_selected = "second")
    session$setInputs(inclusion_edit = 2)
    expect_identical(editor()$cohort, "second")
    expect_identical(editor()$key, "1")
    session$setInputs(editor_type = "require_sex", field_sex = "Female", editor_save = 7)
    expect_identical(sap()$cohorts$second$inclusions[[1]]$sex, "Female")
    expect_identical(sap()$cohorts$first$inclusions, first)

    session$setInputs(inclusion_remove = 2)
    session$setInputs(confirm_remove = 2)
    expect_length(sap()$cohorts$second$inclusions, 0)
    empty <- sap()
    session$setInputs(inclusion_edit = 3, inclusion_duplicate = 2, inclusion_remove = 3,
                      inclusion_order = character())
    expect_null(editor())
    expect_null(pendingRemoval())
    expect_identical(sap(), empty)
  }))
})

test_that("missing required analysis fields produce readable notifications", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("sortable")
  appDir <- system.file("app", package = "OmopSap")
  app <- new.env(parent = globalenv())
  purrr::walk(list.files(file.path(appDir, "R"), full.names = TRUE), \(file) {
    sys.source(file, envir = app)
  })
  sys.source(file.path(appDir, "app.R"), envir = app)
  withr::local_options(OmopSap.output_dir = withr::local_tempdir(), cli.num_colors = 256)

  suppressWarnings(shiny::testServer(app$server, {
    notifications <- list()
    session$sendNotification <- \(type, message) {
      notifications[[length(notifications) + 1]] <<- list(type = type, message = message)
    }
    session$setInputs(cohort_add = 1)
    session$setInputs(editor_type = "death", editor_name = "population", editor_save = 1)
    before <- sap()
    session$setInputs(analysis_add = 1)
    session$setInputs(
      editor_type = "period_prevalence", editor_name = "Period prevalence",
      field_denominator_cohort_name = character(), field_outcome_cohort_name = character(),
      field_interval = "weeks", field_complete_database_intervals = TRUE,
      field_full_contribution = FALSE, field_level = "person", field_strata = "",
      field_include_overall_strata = TRUE, editor_save = 2
    )
    expect_identical(sap(), before)
    expect_identical(editor()$component, "analysis")
    notification <- notifications[[length(notifications)]]
    expect_identical(notification$type, "show")
    expect_identical(notification$message$type, "error")
    expect_match(notification$message$html, "denominator", ignore.case = TRUE)
    expect_match(notification$message$html, "select at least one cohort", ignore.case = TRUE)
    expect_no_match(notification$message$html, "map2", fixed = TRUE)
    expect_no_match(notification$message$html, "\033", fixed = TRUE)

    session$setInputs(field_denominator_cohort_name = "population", editor_save = 3)
    expect_null(editor())
    expect_identical(sap()$analyses$`Period prevalence`$denominator_cohort_name, "population")

    missing <- file.path(tempdir(), "missing-sap.json")
    session$setInputs(load = list(name = basename(missing), datapath = missing, size = 0,
                                  type = "application/json"))
    notification <- notifications[[length(notifications)]]
    expect_identical(notification$message$type, "error")
    expect_match(notification$message$html, "does not exist")
    expect_no_match(notification$message$html, "\033", fixed = TRUE)
  }))
})

test_that("dragging ordered items preserves selections and rejects stale orders", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("sortable")
  appDir <- system.file("app", package = "OmopSap")
  app <- new.env(parent = globalenv())
  purrr::walk(list.files(file.path(appDir, "R"), full.names = TRUE), \(file) {
    sys.source(file, envir = app)
  })
  sys.source(file.path(appDir, "app.R"), envir = app)
  withr::local_options(OmopSap.output_dir = withr::local_tempdir())

  suppressWarnings(shiny::testServer(app$server, {
    updates <- list()
    session$sendInputMessage <- \(inputId, message) {
      updates[[length(updates) + 1]] <<- list(id = inputId, message = message)
    }
    sap(createSap(
      createSapStudy("study1"),
      dataSourceModifications = c(
        createSapDataSourceModification("filter_type", table = "drug_exposure", typeConceptId = 1L),
        createSapDataSourceModification("filter_type", table = "drug_exposure", typeConceptId = 2L),
        createSapDataSourceModification("filter_type", table = "drug_exposure", typeConceptId = 3L)
      ),
      cohorts = c(
        createSapCohort("first", "death", inclusions = c(
          createSapCohortInclusion("require_age", ageRange = c(18, 65)),
          createSapCohortInclusion("require_sex", sex = "Female"),
          createSapCohortInclusion("require_sex", sex = "Male")
        )),
        createSapCohort("second", "death", inclusions = c(
          createSapCohortInclusion("require_sex", sex = "Male"),
          createSapCohortInclusion("require_sex", sex = "Female")
        ))
      ),
      validation = "none"
    ))

    session$setInputs(modification_selected = "1", cohort_selected = "first", inclusion_selected = "2")
    modificationIds <- sortableIds(output$modification_items$html)
    inclusionIds <- sortableIds(output$inclusion_items$html)
    expect_length(modificationIds, 3)
    expect_length(inclusionIds, 3)
    original <- sap()

    session$setInputs(modification_order = modificationIds)
    expect_identical(sap(), original)
    session$setInputs(modification_order = modificationIds[c(1, 1, 3)])
    expect_identical(sap(), original)
    session$setInputs(modification_order = modificationIds[1:2])
    expect_identical(sap(), original)
    session$setInputs(modification_order = modificationIds[c(3, 1, 2)])
    expect_identical(purrr::map_int(sap()$data_source_modifications, "type_concept_id"), c(3L, 1L, 2L))
    expect_identical(updates[[length(updates)]]$id, "modification_selected")
    expect_identical(updates[[length(updates)]]$message$value, "2")
    afterModification <- sap()
    session$setInputs(modification_order = rev(modificationIds))
    expect_identical(sap(), afterModification)

    inclusionIds <- sortableIds(output$inclusion_items$html)
    session$setInputs(inclusion_order = inclusionIds[c(3, 1, 2)])
    expect_identical(purrr::map_chr(sap()$cohorts$first$inclusions, "inclusion_type"),
                     c("require_sex", "require_age", "require_sex"))
    expect_identical(sap()$cohorts$first$inclusions[[1]]$sex, "Male")
    expect_identical(updates[[length(updates)]]$id, "inclusion_selected")
    expect_identical(updates[[length(updates)]]$message$value, "3")
    afterInclusion <- sap()
    session$setInputs(cohort_selected = "second")
    secondIds <- sortableIds(output$inclusion_items$html)
    session$setInputs(inclusion_order = rev(inclusionIds))
    expect_identical(sap(), afterInclusion)
    session$setInputs(inclusion_order = rev(secondIds))
    expect_identical(purrr::map_chr(sap()$cohorts$second$inclusions, "sex"), c("Female", "Male"))
    expect_identical(sap()$cohorts$first$inclusions, afterInclusion$cohorts$first$inclusions)
  }))
})
