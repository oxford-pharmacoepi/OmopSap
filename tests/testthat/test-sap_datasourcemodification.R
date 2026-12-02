trimModification <- function(dataSourceName = character()) {
  createSapDataSourceModification(
    "trim_observation_period", dataSourceName,
    dateRange = c("2010-01-01", "2020-12-31")
  )
}

filterModification <- function(dataSourceName = character()) {
  createSapDataSourceModification(
    "filter_type", dataSourceName,
    table = "drug_exposure", typeConceptId = c(32817L, 32818L)
  )
}

modificationSap <- function() {
  createSap(
    study = createSapStudy("S1"),
    dataSources = c(
      createSapDataSource("Data source A", "A"),
      createSapDataSource("Data source B", "B")
    ),
    validation = "none"
  )
}

test_that("modification constructors create ordered collections and default to all sources", {
  trim <- trimModification(c("B", "A"))
  expect_s3_class(trim, "omop_sap_data_source_modification")
  expect_null(names(trim))
  expect_identical(trim[[1]]$data_source_modification_type, "trim_observation_period")
  expect_identical(trim[[1]]$data_source_name, c("A", "B"))
  expect_identical(trim[[1]]$date_range, as.Date(c("2010-01-01", "2020-12-31")))
  expect_identical(newSapDataSourceModification(trim[[1]]), trim)
  expect_identical(trimModification()[[1]]$data_source_name, character())
  expect_length(newSapDataSourceModification(list()), 0)
})

test_that("modification constructors reject missing, unknown and invalid arguments", {
  expect_error(createSapDataSourceModification("unknown"), "modificationType")
  expect_error(createSapDataSourceModification("trim_observation_period"), "Missing arguments.*dateRange")
  expect_error(
    createSapDataSourceModification("filter_type", table = "drug_exposure"),
    "typeConceptId"
  )
  expect_error(
    createSapDataSourceModification("trim_observation_period", dateRange = c(NA, NA), extra = TRUE),
    "Unexpected fields.*extra"
  )
  expect_error(trimModification(c("A", "A")), "dataSourceName")
  expect_error(trimModification(""), "dataSourceName")
})

test_that("date ranges support open bounds and reject invalid or reversed dates", {
  modification <- createSapDataSourceModification(
    "trim_observation_period", dateRange = c("2010-01-01", NA)
  )
  expect_identical(modification[[1]]$date_range, as.Date(c("2010-01-01", NA)))
  expect_error(
    createSapDataSourceModification("trim_observation_period", dateRange = c("2020-01-01", "2010-01-01")),
    "date_range"
  )
  expect_error(
    createSapDataSourceModification("trim_observation_period", dateRange = c("bad", "2020-01-01")),
    "date_range"
  )
})

test_that("filter modifications normalize tables and type concept IDs", {
  modification <- createSapDataSourceModification(
    "filter_type", table = c("visit_occurrence", "drug_exposure"),
    typeConceptId = c(32818, 32817, 32818)
  )
  expect_identical(modification[[1]]$table, c("drug_exposure", "visit_occurrence"))
  expect_identical(modification[[1]]$type_concept_id, c(32817L, 32818L))
  expect_error(
    createSapDataSourceModification("filter_type", table = "unknown", typeConceptId = 32817),
    "table"
  )
  expect_error(
    createSapDataSourceModification("filter_type", table = "drug_exposure", typeConceptId = 1.5),
    "type_concept_id"
  )
})

test_that("combining modifications preserves step order and repeated steps", {
  trim <- trimModification()
  filter <- filterModification("A")
  combined <- c(trim, filter, trim)
  expect_identical(unclass(combined), list(trim[[1]], filter[[1]], trim[[1]]))
  expect_null(names(combined))
  expect_identical(c(newSapDataSourceModification(list()), trim), trim)
})

test_that("positional assignments replace, append and remove modifications", {
  modifications <- c(trimModification(), filterModification())
  modifications[[1]] <- filterModification("A")
  expect_identical(modifications[[1]], filterModification("A")[[1]])
  modifications[[3]] <- trimModification("B")
  expect_identical(modifications[[3]], trimModification("B")[[1]])
  modifications[[2]] <- NULL
  expect_identical(modifications[[2]], trimModification("B")[[1]])
  expect_s3_class(modifications, "omop_sap_data_source_modification")
  expect_error(modifications[[0]] <- trimModification(), "i")
  expect_error(modifications$step <- trimModification(), "positional")
  expect_error(modifications[1] <- list(trimModification()), "Use.*to edit")
})

test_that("appendDataSourceModification adds steps at the end", {
  sap <- modificationSap()
  updated <- sap |>
    appendDataSourceModification(trimModification()) |>
    appendDataSourceModification(c(filterModification("A"), trimModification()))
  expect_identical(
    unclass(updated$data_source_modifications),
    list(trimModification()[[1]], filterModification("A")[[1]], trimModification()[[1]])
  )
  expect_length(sap$data_source_modifications, 0)
  expect_identical(appendDataSourceModification(sap, newSapDataSourceModification(list())), sap)
  expect_error(appendDataSourceModification(sap, list()), "omop_sap_data_source_modification")
})

test_that("updateDataSourceModification changes one step and retains its source scope", {
  sap <- appendDataSourceModification(modificationSap(), c(trimModification("A"), filterModification()))
  updated <- updateDataSourceModification(sap, 1, dateRange = c("2015-01-01", NA))
  expect_identical(updated$data_source_modifications[[1]]$date_range, as.Date(c("2015-01-01", NA)))
  expect_identical(updated$data_source_modifications[[1]]$data_source_name, "A")
  expect_identical(updated$data_source_modifications[[2]], sap$data_source_modifications[[2]])
  expect_identical(sap$data_source_modifications[[1]], trimModification("A")[[1]])

  updated <- updateDataSourceModification(updated, 1, dataSourceName = character())
  expect_identical(updated$data_source_modifications[[1]]$data_source_name, character())
  expect_error(updateDataSourceModification(sap, 3, dataSourceName = "B"), "modificationId")
  expect_error(updateDataSourceModification(sap, 1, extra = TRUE), "Unexpected fields")
})

test_that("changing modification type replaces the old type-specific parameters", {
  sap <- appendDataSourceModification(modificationSap(), trimModification("A"))
  updated <- updateDataSourceModification(
    sap, 1, modificationType = "filter_type", table = "drug_exposure", typeConceptId = 32817L
  )
  expect_identical(updated$data_source_modifications[[1]], list(
    data_source_modification_type = "filter_type", data_source_name = "A",
    table = "drug_exposure", type_concept_id = 32817L
  ))
  expect_error(updateDataSourceModification(sap, 1, modificationType = "filter_type"), "Missing arguments")
})

test_that("removal uses original step positions and reports unknown positions", {
  sap <- appendDataSourceModification(
    modificationSap(), c(trimModification(), filterModification(), trimModification("A"))
  )
  updated <- removeDataSourceModification(sap, c(1, 2, 1))
  expect_identical(updated$data_source_modifications, trimModification("A"))
  expect_length(sap$data_source_modifications, 3)
  expect_message(updated <- removeDataSourceModification(sap, c(1, 9)), "do not exist")
  expect_identical(updated$data_source_modifications, c(filterModification(), trimModification("A")))
  updated <- removeDataSourceModification(sap, c(1, 2, 3))
  expect_identical(updated$data_source_modifications, newSapDataSourceModification(list()))
  expect_error(removeDataSourceModification(sap, 0), "modificationId")
})

test_that("printing modifications shows positions, types and source scopes", {
  modifications <- c(trimModification(), filterModification("A"))
  output <- capture_messages(printed <- expect_invisible(print(modifications)))
  expect_identical(printed, modifications)
  expect_match(paste(output, collapse = "\n"), "1. trim_observation_period (all data sources)", fixed = TRUE)
  expect_match(paste(output, collapse = "\n"), "2. filter_type (A)", fixed = TRUE)
  output <- capture_messages(print(newSapDataSourceModification(list())))
  expect_match(paste(output, collapse = "\n"), "No Data Source Modifications", fixed = TRUE)
})
