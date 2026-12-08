source(system.file("app", "R", "notifications.R", package = "OmopSap"), local = TRUE)

test_that("notifications show validation errors without formatting or map details", {
  error <- tryCatch(
    purrr::map(list(analysis = 1), \(x) {
      purrr::map(list(cohort = x), \(y) stop("\033[31mCohort is required\033[39m", call. = FALSE))
    }),
    error = identity
  )
  expect_identical(notificationMessage(error), "Cohort is required")
})

test_that("notifications retain contextual errors", {
  error <- simpleError("invalid.csv: \033[31mMissing concept_id\033[39m")
  expect_identical(notificationMessage(error), "invalid.csv: Missing concept_id")
})
