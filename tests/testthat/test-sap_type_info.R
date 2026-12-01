test_that("type discovery lists the available component types", {
  families <- c("cohort", "cohort_inclusion", "data_source_modification", "analysis")
  purrr::walk(families, function(component) {
    capture.output(messages <- capture_messages(info <- sapTypeInfo(component)))

    expect_s3_class(info, "tbl_df")
    expect_named(info, c("type", "label"))
    expect_gt(nrow(info), 0L)
    expect_true(all(nzchar(info$type)))
    expect_true(any(grepl(info$type[[1]], messages, fixed = TRUE)))
  })
})

test_that("type information describes required inputs and defaults", {
  capture.output(capture_messages(info <- sapTypeInfo("cohort_inclusion", "require_age")))
  expect_named(info, c("argument", "type", "default", "description"))
  expect_true(is.na(info$default[info$argument == "ageRange"]))
  expect_identical(info$default[info$argument == "indexDate"], '"cohort_start_date"')
  expect_identical(info$default[info$argument == "atFirst"], "FALSE")

  capture.output(capture_messages(info <- sapTypeInfo("analysis", "incidence")))
  expect_identical(info$type[info$argument == "outcomeCohortName"], "cohort_names")
  expect_identical(info$default[info$argument == "outcomeCohortName"], "NULL")

  capture.output(capture_messages(info <- sapTypeInfo("cohort", "death")))
  expect_equal(nrow(info), 0L)
})

test_that("type discovery rejects unknown components and types", {
  expect_error(sapTypeInfo("unknown"), "component")
  expect_error(sapTypeInfo("cohort", "unknown"), "type")
  expect_error(sapTypeInfo("cohort", sapSchemaVersion = "unsupported"), "sapSchemaVersion")
})
