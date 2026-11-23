test_that("character1 rejects multiple values while text collapses them", {
  expect_error(createStudySap(c("S1", "S2")), "study_id")

  expect_message(
    study <- createStudySap("S1", title = c("First", "Second")),
    "collapsed"
  )
  expect_identical(study$title, "First\nSecond")
  expect_message(study$description <- c("One", "Two"), "collapsed")
  expect_identical(study$description, "One\nTwo")
  expect_error(study$study_id <- c("S2", "S3"), "study_id")
  expect_identical(study$study_id, "S1")
  study$authors <- c("Alice", "Bob")
  expect_identical(study$authors, c("Alice", "Bob"))
})

test_that("study placeholders and missing-value rules agree on creation and edit", {
  study <- createStudySap("S1")
  expect_identical(study$title, "─")
  expect_identical(study$description, "─")
  expect_identical(study$authors, character())

  for (field in names(study)) {
    for (value in list(NULL, NA_character_)) {
      fields <- unclass(study)
      fields[field] <- list(value)
      expect_error(newStudySap(fields), if (is.null(value)) field else "NA")
      expect_error(study[[field]] <- value, field)
    }
  }
  expect_named(study, c("study_id", "title", "authors", "version", "description"))
  expect_error(study$unknown <- NULL, "does not exist")
  expect_false("unknown" %in% names(study))
})

test_that("input validation rejects duplicates before discarding extra fields", {
  fields <- unclass(createStudySap("S1"))
  expect_error(newStudySap(c(fields, list(title = "Duplicate"))), "Duplicated fields")
  expect_error(
    newStudySap(c(fields, list(extra = "One", extra = "Two"))),
    "Duplicated fields"
  )
  expect_error(newStudySap(fields[-1]), "study_id")
  expect_message(
    study <- newStudySap(c(fields, list(extra = "Ignored"))),
    "Extra fields ignored"
  )
  expect_identical(study, createStudySap("S1"))
  expect_identical(newStudySap(rev(fields)), createStudySap("S1"))
})

test_that("both validation entry points reject unknown components", {
  expect_error(validateInput(list(title = "Study"), "unknown"), "Unknown SAP component")
  expect_error(validateObject("Study", "unknown", "title"), "Unknown SAP component")
})

test_that("unknown or malformed value types have explicit errors", {
  expect_error(validationFunction("typo"), "Unknown SAP value type")
  expect_error(validationFunction(NA_character_), "type")
  expect_error(validationFunction(c("text", "character1")), "type")

  schema <- sapSchema
  version <- currentSapSchemaVersion()
  schema[[version]]$omop_sap_study$type[1] <- "typo"
  local_mocked_bindings(sapSchema = schema, .package = "shinySAP")
  expect_error(createStudySap("S1"), "Unknown SAP value type")
})

test_that("a duplicated schema field cannot select multiple validators", {
  schema <- sapSchema
  version <- currentSapSchemaVersion()
  fields <- schema[[version]]$omop_sap_study
  schema[[version]]$omop_sap_study <- rbind(fields, fields[1, ])
  local_mocked_bindings(sapSchema = schema, .package = "shinySAP")
  expect_error(createStudySap("S1"), "defined more than once")
})

test_that("the current schema is the highest numeric version regardless of order", {
  schema <- setNames(rep(list(sapSchema[[1]]), 3), c("0.10.0", "1.0.0", "0.9.0"))
  local_mocked_bindings(sapSchema = schema, .package = "shinySAP")
  expect_identical(supportedSapSchemaVersions(), c("1.0.0", "0.10.0", "0.9.0"))
  expect_identical(currentSapSchemaVersion(), "1.0.0")
})
