test_that("study constructors provide defaults and accept complete metadata", {
  study <- createStudySap("S1")
  expect_s3_class(study, "omop_sap_study")
  expect_identical(study$study_id, "S1")
  expect_identical(study$title, "")
  expect_identical(study$authors, character())
  expect_identical(study$version, "1.0.0")
  expect_identical(study$description, "")

  fields <- list(
    study_id = "S1", title = "A study", authors = c("Alice", "Bob"),
    version = "1.2-3", description = "Study details"
  )
  expect_identical(
    newStudySap(fields),
    createStudySap("S1", "A study", c("Alice", "Bob"), "1.2-3", "Study details")
  )
})

test_that("study constructors validate required fields and values", {
  expect_error(createStudySap(), "studyId")
  expect_error(createStudySap(c("S1", "S2")), "study_id")
  expect_error(createStudySap("S1", authors = NA_character_), "authors")
  expect_error(createStudySap("S1", version = "version 1"), "can only contain numbers")
  expect_error(createStudySap("S1", title = c("Title", NA_character_)), "NA")
  expect_error(newStudySap(list(study_id = "S1")), "Missing")

  fields <- unclass(createStudySap("S1"))
  expect_message(
    study <- newStudySap(c(fields, list(extra = "value"))),
    "Extra fields ignored.*extra"
  )
  expect_identical(study, createStudySap("S1"))
})

test_that("study text vectors are collapsed into paragraphs", {
  expect_message(
    study <- createStudySap("S1", title = c("First", "Second")),
    "title.*collapsed"
  )
  expect_identical(study$title, "First\nSecond")
  expect_message(
    study$description <- c("First paragraph", "Second paragraph"),
    "description.*collapsed"
  )
  expect_identical(study$description, "First paragraph\nSecond paragraph")
})

test_that("study fields can be edited and reset with validated assignments", {
  study <- createStudySap("S1")
  study$title <- "Updated title"
  study[["authors"]] <- c("Alice", "Bob")
  expect_identical(study$title, "Updated title")
  expect_identical(study$authors, c("Alice", "Bob"))

  expect_error(study$title <- 123, "title")
  expect_error(study$version <- "invalid", "can only contain numbers")
  expect_error(study$unknown <- "value", "does not exist")
  expect_error(study$title <- NULL, "title")
  expect_error(study["title"] <- list("A title"), "Use.*to edit individual study fields")

  study$title <- ""
  study$authors <- character()
  expect_identical(study, createStudySap("S1"))
})

test_that("updateStudy changes selected metadata without changing its input", {
  sap <- createSap(createStudySap("S1", "Original title"), validation = "none")
  updated <- sap |>
    updateStudy("title", "Updated title") |>
    updateStudy("description", "Updated description") |>
    updateStudy("authors", c("Alice", "Bob"))

  expect_identical(
    updated$study,
    createStudySap("S1", "Updated title", c("Alice", "Bob"), description = "Updated description")
  )
  expect_identical(sap$study$title, "Original title")
  expect_identical(updated$data_sources, sap$data_sources)
  expect_s3_class(updated, "omop_sap")

  updated <- updated |>
    updateStudy("title", "") |>
    updateStudy("description", "") |>
    updateStudy("authors", character())
  expect_identical(updated$study, createStudySap("S1"))
})

test_that("updateStudy rejects unknown fields and invalid values", {
  sap <- createSap(createStudySap("S1"), validation = "none")
  expect_error(updateStudy(list(), "title", "A study"), "omop_sap")
  expect_error(updateStudy(sap, "unknown", "value"), "does not exist")
  expect_error(updateStudy(sap, "title", 123), "title")
  expect_error(updateStudy(sap, "authors", NULL), "authors")
})

test_that("study printing shows metadata and can hide the description", {
  study <- createStudySap("S1", "A study", c("Alice", "Bob"), description = "Details")
  output <- capture_messages(printed <- expect_invisible(print(study)))
  expect_identical(printed, study)
  expect_match(paste(output, collapse = "\n"), "Study ID: S1", fixed = TRUE)
  expect_match(paste(output, collapse = "\n"), "Authors: Alice & Bob", fixed = TRUE)
  expect_match(paste(output, collapse = "\n"), "Description: Details", fixed = TRUE)

  output <- capture_messages(print(study, description = FALSE))
  expect_false(any(grepl("Description|Details", output)))

  output <- capture_messages(print(createStudySap("S1")))
  expect_match(paste(output, collapse = "\n"), "Title: \u2500", fixed = TRUE)
  expect_match(paste(output, collapse = "\n"), "Description: \u2500", fixed = TRUE)
})
