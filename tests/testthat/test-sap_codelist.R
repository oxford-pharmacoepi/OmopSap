test_that("createSap accepts all supported codelist types", {
  plain <- omopgenerics::newCodelist(list(codes = c(3L, 1L), empty = integer()))
  detailed <- omopgenerics::newCodelistWithDetails(list(details = dplyr::tibble(
    concept_id = 2L, concept_name = "Example", notes = NA_character_
  )))
  expression <- omopgenerics::newConceptSetExpression(list(expression = dplyr::tibble(
    concept_id = 4L, excluded = FALSE, descendants = TRUE, mapped = FALSE
  )))

  sap <- createSap(
    createSapStudy("S1"), codelists = list(plain, detailed, expression)
  )

  expect_s3_class(sap$codelists, "omop_sap_codelist")
  expect_named(sap$codelists, c("codes", "details", "empty", "expression"))
  expect_identical(sap$codelists$codes$content$concept_id, c(1L, 3L))
  expect_identical(sap$codelists$empty$content$concept_id, integer())
  expect_identical(sap$codelists$details$content, detailed$details)
  expect_identical(sap$codelists$expression$content, expression$expression)
  expect_identical(sap$codelists$expression$type, "concept_set_expression")
  expect_invisible(print(sap$codelists))
})

test_that("codelist columns are converted to the package's documented types", {
  detailed <- omopgenerics::newCodelistWithDetails(list(details = dplyr::tibble(
    concept_id = c(1, 2),
    valid_start_date = c("2026-01-01", NA),
    valid_end_date = c(NA, "2026-12-31"),
    excluded = c(1, 0), descendants = c("TRUE", "FALSE"), mapped = c(TRUE, NA),
    score = c(1.5, NA_real_), category = factor(c("first", NA))
  )))
  original <- detailed

  sap <- createSap(createSapStudy("S1"), codelists = detailed)

  expect_identical(sap$codelists$details$content, dplyr::tibble(
    concept_id = c(1L, 2L),
    valid_start_date = as.Date(c("2026-01-01", NA)),
    valid_end_date = as.Date(c(NA, "2026-12-31")),
    excluded = c(TRUE, FALSE), descendants = c(TRUE, FALSE), mapped = c(TRUE, NA),
    score = c("1.5", NA_character_), category = c("first", NA_character_)
  ))
  expect_identical(detailed, original)
})

test_that("invalid codelist dates are rejected instead of becoming missing", {
  detailed <- omopgenerics::newCodelistWithDetails(list(details = dplyr::tibble(
    concept_id = c(1L, 2L), valid_end_date = c("2024-01-01", "2024-02-30")
  )))

  expect_error(createSap(createSapStudy("S1"), codelists = detailed), "valid_end_date")
})

test_that("codelists can be appended, replaced, and removed by name", {
  sap <- createSap(createSapStudy("S1"))
  plain <- omopgenerics::newCodelist(list(cases = c(1L, 2L)))
  detailed <- omopgenerics::newCodelistWithDetails(list(comparator = dplyr::tibble(
    concept_id = 3L, concept_name = "Comparator"
  )))

  added <- appendCodelist(sap, plain, detailed)
  expect_named(added$codelists, c("cases", "comparator"))
  expect_length(sap$codelists, 0)

  replacement <- omopgenerics::newConceptSetExpression(list(cases = dplyr::tibble(
    concept_id = 4L, excluded = FALSE, descendants = TRUE, mapped = FALSE
  )))
  updated <- updateCodelist(added, replacement)
  expect_identical(updated$codelists$cases$type, "concept_set_expression")
  expect_identical(updated$codelists$cases$content, replacement$cases)
  expect_identical(updated$codelists$comparator, added$codelists$comparator)
  expect_identical(added$codelists$cases$content$concept_id, c(1L, 2L))

  removed <- removeCodelist(updated, c("cases", "comparator"))
  expect_length(removed$codelists, 0)
  expect_s3_class(removed$codelists, "omop_sap_codelist")
})

test_that("updateCodelist also adds new names and empty updates preserve the SAP", {
  sap <- createSap(createSapStudy("S1"))
  codes <- omopgenerics::newCodelist(list(cases = 1L))

  expect_identical(updateCodelist(sap, codes), appendCodelist(sap, codes))
  expect_identical(appendCodelist(sap, list()), sap)
  expect_identical(updateCodelist(sap), sap)
})

test_that("codelist operations reject unsupported inputs and duplicate names", {
  codes <- omopgenerics::newCodelist(list(cases = 1L))
  sap <- createSap(createSapStudy("S1"), codelists = codes)

  expect_error(createSap(createSapStudy("S1"), codelists = 1), "codelist")
  expect_error(appendCodelist(sap, codes), "Duplicated names.*cases")
  expect_error(updateCodelist(sap, codes, codes), "Duplicated names.*cases")
  expect_error(removeCodelist(sap, 1), "codelistName")
  expect_message(unchanged <- removeCodelist(sap, "unknown"), "unknown.*does not exist")
  expect_identical(unchanged, sap)
})

test_that("codelist collections support combining and single-entry assignment", {
  codes <- omopgenerics::newCodelist(list(cases = 1L))
  sap <- createSap(createSapStudy("S1"), codelists = codes)
  detailed <- omopgenerics::newCodelistWithDetails(list(comparator = dplyr::tibble(
    concept_id = 2L, concept_name = "Comparator"
  )))

  combined <- c(sap$codelists, detailed)
  expect_named(combined, c("cases", "comparator"))
  expect_identical(combined$comparator$content, detailed$comparator)
  expect_error(c(combined, codes), "Duplicated names.*cases")

  combined$cases <- detailed
  expect_identical(combined$cases$content, detailed$comparator)
  combined[["comparator"]] <- NULL
  expect_named(combined, "cases")
  expect_error(combined$cases <- 2L, "supported codelist")
  expect_error(
    combined$cases <- omopgenerics::newCodelist(list(a = 1L, b = 2L)),
    "exactly one codelist"
  )
  combined$cases <- NULL
  expect_length(combined, 0)
  expect_s3_class(combined, "omop_sap_codelist")
})
