test_that("review follows SAP changes and reports missing references", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  appDir <- system.file("app", package = "OmopSap")
  source(file.path(appDir, "R", "notifications.R"), local = TRUE)
  source(file.path(appDir, "R", "mod_review.R"), local = TRUE)

  sap <- shiny::reactiveVal(NULL)
  suppressWarnings(shiny::testServer(reviewServer, args = list(sap = sap), {
    expect_match(output$problems$html, "Complete the required fields")
    sap(createSap(
      createSapStudy("S1"),
      cohorts = createSapCohort("cases", "concept", conceptSet = "missing"),
      validation = "none"
    ))
    session$flushReact()
    expect_match(output$json, '"S1"')
    expect_match(output$problems$html, "undefined codelist")
    sap(appendCodelist(sap(), omopgenerics::newCodelist(list(missing = 1L))))
    session$flushReact()
    expect_null(output$problems)
    expect_match(output$json, '"concept_id"')
    previewPath("stale.html")
    sap(NULL)
    session$flushReact()
    expect_match(output$problems$html, "Complete the required fields")
    expect_null(previewPath())
  }))
})

test_that("review offers each export format", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  appDir <- system.file("app", package = "OmopSap")
  source(file.path(appDir, "R", "notifications.R"), local = TRUE)
  source(file.path(appDir, "R", "mod_review.R"), local = TRUE)

  ui <- htmltools::renderTags(reviewUi("review"))$html
  purrr::walk(c("JSON", "Word", "HTML", "Markdown"), \(type) {
    expect_match(ui, paste("Download", type), fixed = TRUE)
  })
})

test_that("review exports documents and clears stale previews", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("knitr")
  skip_if_not_installed("rmarkdown")
  withr::local_envvar(c(RSTUDIO_PANDOC = Sys.getenv("RSTUDIO_PANDOC", unset = NA_character_)))
  skip_if_not(OmopSap:::ensurePandoc(quiet = TRUE), "Pandoc is not available")
  appDir <- system.file("app", package = "OmopSap")
  source(file.path(appDir, "R", "notifications.R"), local = TRUE)
  source(file.path(appDir, "R", "mod_review.R"), local = TRUE)

  sap <- shiny::reactiveVal(createSap(createSapStudy("S1")))
  suppressWarnings(shiny::testServer(reviewServer, args = list(sap = sap), {
    session$setInputs(refresh = 1)
    session$flushReact()
    path <- previewPath()
    directory <- dirname(path)
    prefix <- previewPrefix()
    expect_true(file.exists(path))
    expect_true(prefix %in% names(shiny::resourcePaths()))
    expect_match(paste(readLines(path, warn = FALSE), collapse = "\n"), "S1")

    html <- output$htmlDownload
    markdown <- output$markdownDownload
    word <- output$wordDownload
    expect_match(paste(readLines(html, warn = FALSE), collapse = "\n"), "S1")
    expect_match(paste(readLines(markdown, warn = FALSE), collapse = "\n"), "S1")
    expect_true("word/document.xml" %in% utils::unzip(word, list = TRUE)$Name)

    sap(createSap(createSapStudy("S2")))
    session$flushReact()
    expect_null(previewPath())
    expect_false(dir.exists(directory))
    expect_false(prefix %in% names(shiny::resourcePaths()))
  }))
})

test_that("document preview renders typed fields and ordered inclusions", {
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("knitr")
  withr::local_envvar(c(RSTUDIO_PANDOC = Sys.getenv("RSTUDIO_PANDOC", unset = NA_character_)))
  skip_if_not(OmopSap:::ensurePandoc(quiet = TRUE), "Pandoc is not available")
  sap <- createSap(
    createSapStudy("S1"),
    dataSourceModifications = createSapDataSourceModification(
      "trim_observation_period", dateRange = as.Date(c(NA, "2024-01-01"))
    ),
    codelists = omopgenerics::newCodelist(list(diabetes = 1L)),
    cohorts = c(
      createSapCohort("population", "denominator"),
      createSapCohort(
        "cases", "concept", conceptSet = "diabetes",
        inclusions = c(
          createSapCohortInclusion("require_age", ageRange = c(18L, 65L)),
          createSapCohortInclusion("require_sex", sex = "Female")
        )
      )
    ),
    analyses = createSapAnalysis(
      "incidence", "incidence", denominatorCohortName = "population",
      outcomeCohortName = "cases"
    )
  )
  html <- exportSap(sap, path = withr::local_tempdir(), type = "html") |>
    readLines(warn = FALSE) |>
    paste(collapse = "\n")
  expect_match(html, "trim_observation_period")
  expect_match(html, "2024-01-01")
  expect_match(html, "require_age")
  expect_match(html, "require_sex")
  expect_lt(regexpr("require_age", html)[[1]], regexpr("require_sex", html)[[1]])
  expect_match(html, "diabetes")
  expect_match(html, "incidence")
})
