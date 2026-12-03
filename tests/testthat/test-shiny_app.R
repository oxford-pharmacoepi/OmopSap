test_that("the app launcher rejects an invalid output directory argument", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("htmltools")

  expect_error(runSapApp(outputDir = NA_character_, launch.browser = FALSE), "outputDir")
})
