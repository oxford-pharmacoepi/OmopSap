source(system.file("app", "R", "schema_fields.R", package = "OmopSap"), local = TRUE)

test_that("all registered typed fields have supported controls", {
  skip_if_not_installed("shiny")
  components <- c("analysis", "base_cohort", "cohort_inclusion", "data_source_modification")
  discriminators <- c("analysis_type", "cohort_type", "cohort_inclusion_type", "modification_type")

  for (component in components) {
    for (type in sapSchemaInfo(component)$type_id) {
      fields <- schemaFields(component, type) |>
        dplyr::filter(!.data$type %in% .env$discriminators)
      for (i in seq_len(nrow(fields))) {
        expect_silent(htmltools::renderTags(schemaFieldUi(fields[i, ], "field")))
      }
    }
  }
})

test_that("schema defaults survive editing", {
  components <- c("analysis", "base_cohort", "cohort_inclusion")
  for (component in components) {
    for (type in sapSchemaInfo(component)$type_id) {
      fields <- schemaFields(component, type) |>
        dplyr::filter(!is.na(.data$default))
      for (i in seq_len(nrow(fields))) {
        field <- fields[i, ]
        expected <- field$default_value[[1]]
        fieldType <- field$type[[1]]
        inputValue <- if (fieldType %in% c("intervals", "strata")) {
          paste(purrr::map_chr(expected, \(x) paste(x, collapse = ", ")), collapse = "\n")
        } else if (fieldType %in% c("interval", "date_range")) {
          if (is.null(expected)) "" else paste(as.character(expected), collapse = ", ")
        } else if (fieldType %in% c("character", "character_vector")) {
          paste(expected, collapse = "\n")
        } else if (is.null(expected)) {
          ""
        } else {
          expected
        }
        actual <- schemaFieldValue(field, list(field = inputValue), "field")
        expect_equal(actual, expected, info = paste(component, type, field$argument[[1]]))
      }
    }
  }
})

test_that("complex fields retain their values and reject malformed input", {
  field <- function(type, default = NA_character_) {
    dplyr::tibble(argument = "example", type = type, default = default)
  }
  expect_equal(schemaFieldValue(field("interval"), list(x = "-2, Inf"), "x"), c(-2, Inf))
  expect_equal(schemaFieldValue(field("intervals"), list(x = "0, 17\n18, Inf"), "x"),
               list(c(0, 17), c(18, Inf)))
  expect_equal(schemaFieldValue(field("strata"), list(x = "age, sex\nyear"), "x"),
               list(c("age", "sex"), "year"))
  expect_equal(schemaFieldValue(field("date_range"), list(x = "NA, 2020-01-01"), "x"),
               as.Date(c(NA, "2020-01-01")))
  expect_null(schemaFieldValue(field("date", "NULL"), list(x = ""), "x"))
  expect_null(schemaFieldValue(field("logical1", "NULL"), list(x = ""), "x"))
  expect_true(schemaFieldValue(field("logical1", "NULL"), list(x = "TRUE"), "x"))
  expect_false(schemaFieldValue(field("logical1", "NULL"), list(x = "FALSE"), "x"))
  expect_null(schemaFieldValue(field("cohort_names", "NULL"), list(x = character()), "x"))
  expect_error(schemaFieldValue(field("interval"), list(x = "0, invalid"), "x"), "two numbers")
  expect_error(schemaFieldValue(field("date"), list(x = "not a date"), "x"), "YYYY-MM-DD")
})

test_that("optional blanks preserve existing missing and empty values", {
  field <- dplyr::tibble(argument = "description", type = "text", required = FALSE)
  expect_identical(schemaFieldValue(field, list(x = ""), "x"), NA_character_)
  expect_identical(schemaFieldValue(field, list(x = ""), "x", original = ""), "")
  expect_identical(schemaFieldValue(field, list(x = ""), "x", original = NA_character_), NA_character_)
  expect_identical(schemaFieldValue(field, list(x = "new text"), "x", original = ""), "new text")
})

test_that("new unsupported field types fail visibly", {
  skip_if_not_installed("shiny")
  field <- dplyr::tibble(argument = "example", type = "not_supported")
  expect_error(schemaFieldUi(field, "field"), "Unsupported schema field type")
})

test_that("unchanged numeric fields retain their storage type", {
  field <- function(type) dplyr::tibble(argument = "example", type = type)
  expect_identical(schemaFieldValue(field("integer"), list(x = "2"), "x", 2L), 2L)
  expect_identical(schemaFieldValue(field("integer"), list(x = "3"), "x", 2L), 3)
  expect_identical(schemaFieldValue(field("interval"), list(x = "1, 5"), "x", c(1L, 5L)),
                   c(1L, 5L))
  intervals <- list(c(0L, 17L), c(18L, 100L))
  expect_identical(schemaFieldValue(field("intervals"), list(x = "0, 17\n18, 100"), "x", intervals),
                   intervals)
  expect_identical(schemaFieldValue(field("omop_type_concept_ids"), list(x = "1\n2"), "x", c(1L, 2L)),
                   c(1L, 2L))
  expect_error(schemaFieldValue(field("interval"), list(x = "1, invalid"), "x", c(1L, 5L)),
               "two numbers")
})
