test_that("codelist assignments store normalized content for each supported type", {
  details <- dplyr::tibble(concept_id = 3L, concept_name = "Example")
  expression <- dplyr::tibble(
    concept_id = 4L, excluded = FALSE, descendants = TRUE, mapped = FALSE
  )
  values <- list(
    codelist = omopgenerics::newCodelist(list(source = 2L)),
    codelist_with_details = omopgenerics::newCodelistWithDetails(list(source = details)),
    concept_set_expression = omopgenerics::newConceptSetExpression(list(source = expression))
  )
  contents <- list(
    codelist = dplyr::tibble(concept_id = 2L),
    codelist_with_details = details,
    concept_set_expression = expression
  )

  for (type in names(values)) {
    codelists <- prepareCodelists(omopgenerics::newCodelist(list(existing = 1L)))
    original <- codelists$existing
    expected <- list(type = type, content = contents[[type]])

    codelists[["added"]] <- values[[type]]
    expect_identical(codelists$added, expected)
    expect_identical(codelists$existing, original)
    codelists$existing <- values[[type]]
    expect_identical(codelists$existing, expected)
    expect_named(codelists, c("existing", "added"))
    expect_s3_class(codelists, "omop_sap_codelist")
    output <- capture.output(messages <- capture_messages(expect_invisible(print(codelists))))
    title <- switch(type,
      codelist = "Codelists",
      codelist_with_details = "Codelists with details",
      concept_set_expression = "Concept set expressions"
    )
    expect_true(any(grepl(paste0("2 ", title, ":"), messages, fixed = TRUE)))
    expect_true(all(vapply(c("added", "existing"), function(name) {
      any(grepl(name, output, fixed = TRUE))
    }, logical(1))))
  }
})

test_that("single-field codelist assignments reject empty and multiple entries", {
  codelists <- prepareCodelists(omopgenerics::newCodelist(list(existing = 1L)))
  original <- codelists
  expect_error(
    codelists$existing <- omopgenerics::newCodelist(list()),
    "exactly one codelist"
  )
  expect_error(
    codelists[["added"]] <- omopgenerics::newCodelist(list(a = 2L, b = 3L)),
    "exactly one codelist"
  )
  expect_identical(codelists, original)
})

test_that("NULL still removes a codelist through either assignment method", {
  codelists <- prepareCodelists(omopgenerics::newCodelist(list(a = 1L, b = 2L)))
  codelists$a <- NULL
  expect_named(codelists, "b")
  codelists[["b"]] <- NULL
  expect_length(codelists, 0)
  expect_s3_class(codelists, "omop_sap_codelist")
})

test_that("c combines prepared codelists with all supported raw types", {
  prepared <- prepareCodelists(omopgenerics::newCodelist(list(z = 1L)))
  plain <- omopgenerics::newCodelist(list(a = 2L))
  details <- dplyr::tibble(concept_id = 3L, concept_name = "Example")
  detailed <- omopgenerics::newCodelistWithDetails(list(b = details))
  expression <- dplyr::tibble(
    concept_id = 4L, excluded = FALSE, descendants = TRUE, mapped = FALSE
  )
  concept_set <- omopgenerics::newConceptSetExpression(list(c = expression))

  combined <- c(prepared, plain, detailed, concept_set)
  expect_s3_class(combined, "omop_sap_codelist")
  expect_named(combined, c("a", "b", "c", "z"))
  expect_identical(combined$a, list(type = "codelist", content = dplyr::tibble(concept_id = 2L)))
  expect_identical(combined$b, list(type = "codelist_with_details", content = details))
  expect_identical(combined$c, list(type = "concept_set_expression", content = expression))
  expect_identical(combined$z, prepared$z)
  expect_identical(names(prepared), "z")
})

test_that("c combines prepared collections without adding argument names", {
  first <- prepareCodelists(omopgenerics::newCodelist(list(b = 1L)))
  second <- prepareCodelists(omopgenerics::newCodelist(list(a = 2L)))

  expect_identical(c(first = first, second = second), prepareCodelists(list(first, second)))
  expect_identical(c(first), first)
})

test_that("c rejects duplicate names across prepared and raw codelists", {
  prepared <- prepareCodelists(omopgenerics::newCodelist(list(a = 1L)))
  duplicate <- omopgenerics::newCodelistWithDetails(list(a = dplyr::tibble(concept_id = 2L)))

  expect_error(c(prepared, duplicate), "Duplicated names.*a")
  expect_error(c(prepared, prepared), "Duplicated names.*a")
  expect_error(c(first = prepared, second = duplicate), "Duplicated names.*a")
})

test_that("preparation handles empty and nested codelist collections", {
  empty <- prepareCodelists(list())
  expect_identical(empty, structure(list(), class = c("omop_sap_codelist", "list")))
  expect_identical(prepareCodelists(empty), empty)

  first <- omopgenerics::newCodelist(list(b = 1L))
  second <- omopgenerics::newCodelist(list(a = 2L))
  combined <- prepareCodelists(list(list(first), second))
  expect_named(combined, c("a", "b"))
  expect_identical(combined$a$content$concept_id, 2L)
  expect_identical(combined$b$content$concept_id, 1L)
})

test_that("unsupported inputs and assignment methods cannot corrupt codelists", {
  expect_error(prepareCodelists(1L), "has to be a")
  codelists <- prepareCodelists(omopgenerics::newCodelist(list(a = 1L)))
  original <- codelists

  expect_error(codelists$a <- 2L, "must be a")
  expect_error(codelists[["a"]] <- list(concept_id = 2L), "must be a")
  expect_error(codelists["a"] <- list(2L), "Use.*to add or edit codelists")
  expect_identical(codelists, original)
})

test_that("printed names truncate and fill columns from top to bottom", {
  withr::local_options(list(cli.width = 40))
  expect_identical(
    capture.output(printNames(c("short", strrep("a", 40)))),
    c(" - short", paste0(" - ", strrep("a", 28), "..."))
  )

  withr::local_options(list(cli.width = 70))
  expect_identical(
    capture.output(printNames(as.character(1:6))),
    sprintf(" - %-32s - %s", 1:3, 4:6)
  )
  expect_identical(
    capture.output(printNames(as.character(1:5))),
    c(sprintf(" - %-32s - %s", 1:2, 4:5), " - 3")
  )
})

sapWithCodelists <- function() {
  createSap(
    study = createStudySap("example"),
    codelists = omopgenerics::newCodelist(list(b = 1L, d = 2L))
  )
}

test_that("appendCodelist combines supported types and preserves its inputs", {
  sap <- sapWithCodelists()
  original <- sap
  plain <- omopgenerics::newCodelist(list(a = c(3L, 4L)))
  detailed <- omopgenerics::newCodelistWithDetails(list(
    c = dplyr::tibble(concept_id = 5L, concept_name = "Example")
  ))
  expression <- omopgenerics::newConceptSetExpression(list(
    e = dplyr::tibble(
      concept_id = 6L, excluded = FALSE, descendants = TRUE, mapped = FALSE
    )
  ))
  inputs <- list(plain, detailed, expression)
  originalInputs <- inputs

  updated <- appendCodelist(sap, first = plain, second = detailed, third = expression)
  expect_s3_class(updated, "omop_sap")
  expect_s3_class(updated$codelists, "omop_sap_codelist")
  expect_named(updated$codelists, letters[1:5])
  expect_identical(updated$codelists$a$content$concept_id, c(3L, 4L))
  expect_identical(updated$codelists$c$type, "codelist_with_details")
  expect_identical(updated$codelists$c$content, detailed$c)
  expect_identical(updated$codelists$e$type, "concept_set_expression")
  expect_identical(updated$codelists$e$content, expression$e)
  expect_identical(updated$codelists$b, sap$codelists$b)
  expect_identical(updated$codelists$d, sap$codelists$d)
  expect_identical(updated$study, sap$study)
  expect_identical(appendCodelist(sap, inputs), updated)
  expect_identical(appendCodelist(sap, prepareCodelists(inputs)), updated)
  expect_identical(sap, original)
  expect_identical(inputs, originalInputs)
})

test_that("appendCodelist and updateCodelist support empty collections", {
  sap <- sapWithCodelists()
  empty <- createSap(createStudySap("example"))
  addition <- omopgenerics::newCodelist(list(a = 1L))
  for (fun in list(appendCodelist, updateCodelist)) {
    expect_identical(fun(sap), sap)
    expect_identical(fun(sap, list()), sap)
    expect_identical(fun(sap, prepareCodelists(list())), sap)
    expect_identical(fun(empty), empty)
    expect_identical(fun(empty, addition)$codelists, prepareCodelists(addition))
  }
})

test_that("appendCodelist and updateCodelist reject invalid inputs and duplicate names", {
  sap <- sapWithCodelists()
  original <- sap
  plain <- omopgenerics::newCodelist(list(a = 1L))
  detailed <- omopgenerics::newCodelistWithDetails(list(
    a = dplyr::tibble(concept_id = 2L)
  ))
  for (fun in list(appendCodelist, updateCodelist)) {
    expect_error(fun(unclass(sap), plain), "omop_sap")
    for (value in list(NULL, 123, "a", list(a = 1L))) {
      expect_error(fun(sap, value), "has to be a")
    }
    expect_error(fun(sap, plain, detailed), "Duplicated names.*a")
    expect_error(fun(sap, prepareCodelists(plain), plain), "Duplicated names.*a")
    expect_error(fun(sap, first = plain, second = plain), "Duplicated names.*a")
  }
  expect_error(appendCodelist(sap, sap$codelists), "Duplicated names.*b.*d")
  expect_error(
    appendCodelist(sap, omopgenerics::newCodelist(list(b = 3L))),
    "Duplicated names.*b"
  )
  expect_identical(sap, original)
})

test_that("updateCodelist replaces whole entries, adds new names and preserves inputs", {
  sap <- sapWithCodelists()
  original <- sap
  detailed <- omopgenerics::newCodelistWithDetails(list(
    b = dplyr::tibble(concept_id = c(3L, 4L), concept_name = c("First", "Second"))
  ))
  expression <- omopgenerics::newConceptSetExpression(list(
    d = dplyr::tibble(
      concept_id = 5L, excluded = FALSE, descendants = TRUE, mapped = FALSE
    )
  ))
  addition <- omopgenerics::newCodelist(list(a = 6L))
  inputs <- list(detailed, expression, addition)
  originalInputs <- inputs

  updated <- updateCodelist(sap, first = detailed, second = expression, third = addition)
  expect_s3_class(updated, "omop_sap")
  expect_s3_class(updated$codelists, "omop_sap_codelist")
  expect_named(updated$codelists, c("a", "b", "d"))
  expect_identical(updated$codelists$b, list(type = "codelist_with_details", content = detailed$b))
  expect_identical(updated$codelists$d, list(type = "concept_set_expression", content = expression$d))
  expect_identical(updated$codelists$a$content$concept_id, 6L)
  expect_identical(updated$study, sap$study)
  expect_identical(updateCodelist(sap, inputs), updated)
  expect_identical(updateCodelist(sap, prepareCodelists(inputs)), updated)

  replaced <- updateCodelist(sap, replacement = detailed)
  expect_named(replaced$codelists, c("b", "d"))
  expect_identical(replaced$codelists$b, updated$codelists$b)
  expect_identical(replaced$codelists$d, sap$codelists$d)
  restored <- updateCodelist(replaced, omopgenerics::newCodelist(list(b = 7L)))
  expect_identical(restored$codelists$b, list(type = "codelist", content = dplyr::tibble(concept_id = 7L)))
  expect_identical(sap, original)
  expect_identical(inputs, originalInputs)
})

test_that("removeCodelist removes one or several entries and preserves container classes", {
  sap <- sapWithCodelists()
  original <- sap
  updated <- removeCodelist(sap, "b")
  expect_s3_class(updated, "omop_sap")
  expect_s3_class(updated$codelists, "omop_sap_codelist")
  expect_named(updated$codelists, "d")
  expect_identical(updated$codelists$d, sap$codelists$d)
  expect_identical(updated$study, sap$study)

  removed <- removeCodelist(sap, c("d", "b"))
  expect_identical(removed$codelists, prepareCodelists(list()))
  expect_identical(sap, original)
})

test_that("removeCodelist reports unknown names while removing known entries", {
  sap <- sapWithCodelists()
  expect_message(unchanged <- removeCodelist(sap, "unknown"), "unknown.*does not exist")
  expect_identical(unchanged, sap)
  expect_message(updated <- removeCodelist(sap, c("b", "unknown", "d")), "unknown.*does not exist")
  expect_identical(updated$codelists, prepareCodelists(list()))
  expect_message(unchanged <- removeCodelist(updated, "b"), "b.*does not exist")
  expect_identical(unchanged, updated)
})

test_that("removeCodelist validates all names before removing entries", {
  sap <- sapWithCodelists()
  original <- sap
  expect_error(removeCodelist(unclass(sap), "b"), "omop_sap")
  for (value in list(NULL, character(), NA_character_, "", 1, list("b"), c("b", NA_character_), c("b", ""))) {
    expect_error(removeCodelist(sap, value), "codelistName")
  }
  expect_identical(sap, original)
})

test_that("codelist mutation helpers are exported", {
  exports <- getNamespaceExports("shinySAP")
  for (name in c("appendCodelist", "removeCodelist", "updateCodelist")) {
    expect_true(name %in% exports, info = name)
  }
})
