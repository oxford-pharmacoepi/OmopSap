test_that("schema information lists registered types", {
  components <- c("cohort", "cohort_inclusion", "data_source_modification", "analysis")
  purrr::walk(components, \(component) {
    types <- sapSchemaInfo(component)
    expect_s3_class(types, "tbl_df")
    expect_true(all(c("object", "type_id", "label") %in% names(types)))
    expect_gt(nrow(types), 0L)
    expect_true(all(nzchar(types$type_id)))
  })
  expect_identical(sapSchemaInfo("cohort"), sapSchemaInfo("base_cohort"))
})

test_that("schema information returns fields for selected types", {
  fields <- sapSchemaInfo("cohort_inclusion", "require_age")
  expect_true(all(c("inclusion_type", "age_range", "index_date", "at_first") %in% fields$argument))
  expect_true(fields$required[fields$argument == "age_range"])
  expect_identical(fields$default_value[[which(fields$argument == "index_date")]], "cohort_start_date")
  expect_identical(fields$default_value[[which(fields$argument == "at_first")]], FALSE)

  fields <- sapSchemaInfo("analysis", "incidence")
  expect_identical(fields$type[fields$argument == "outcome_cohort_name"], "cohort_names")
  expect_null(fields$default_value[[which(fields$argument == "outcome_cohort_name")]])
  expect_identical(sapSchemaInfo("cohort", "death"), sapSchemaInfo("base_cohort", "death"))
  expect_true("cohort_type" %in% sapSchemaInfo("cohort", "death")$argument)
})

test_that("untyped components return their fields", {
  fields <- sapSchemaInfo("study")
  expect_s3_class(fields, "tbl_df")
  expect_true(all(c("study_id", "title", "authors") %in% fields$argument))
  expect_true("section" %in% names(sapSchemaInfo("data_source")))
})

test_that("schema metadata includes common fields, defaults and descriptions", {
  fields <- sapSchemaInfo("analysis", "incidence")
  expect_s3_class(fields, "tbl_df")
  expect_true(all(c("analysis_type", "denominator_cohort_name") %in% fields$argument))
  expect_true(fields$required[fields$argument == "denominator_cohort_name"])
  expect_false(fields$required[fields$argument == "repeated_events"])
  expect_identical(fields$default_value[[which(fields$argument == "repeated_events")]], FALSE)

  fields <- sapSchemaInfo("data_source_modification", "filter_type")
  expect_true(all(c("data_source_name", "table", "type_concept_id") %in% fields$argument))
  expect_true(nzchar(fields$description[fields$argument == "type_concept_id"]))
  expect_identical(fields$default_value[[which(fields$argument == "data_source_name")]], character())
})

test_that("registered types and fields can be extended through schema data", {
  version <- currentSapSchemaVersion()
  types <- OmopSap:::sapTypes
  schemas <- OmopSap:::sapSchema
  types[[version]] <- dplyr::bind_rows(
    types[[version]],
    dplyr::tibble(object = "data_source_modification", type_id = "new_filter", label = "New filter"),
    dplyr::tibble(object = "data_source_modification", type_id = "no_parameters", label = "No parameters")
  )
  schemas[[version]][["omop_sap_data_source_modification"]] <- dplyr::bind_rows(
    schemas[[version]][["omop_sap_data_source_modification"]],
    dplyr::tibble(type = "new_filter", parameter = "newField", value = "character1", description = "New field.")
  )
  local_mocked_bindings(sapTypes = types, sapSchema = schemas, .package = "OmopSap")

  expect_true("new_filter" %in% sapSchemaInfo("data_source_modification")$type_id)
  fields <- sapSchemaInfo("data_source_modification", "new_filter")
  expect_identical(fields$type[fields$argument == "new_field"], "character1")
  expect_identical(fields$description[fields$argument == "new_field"], "New field.")
  modification <- createSapDataSourceModification("new_filter", newField = "value")
  expect_identical(modification[[1]]$new_field, "value")
  expect_length(createSapDataSourceModification("no_parameters")[[1]], 2L)
})

test_that("schema metadata rejects unknown types and versions", {
  expect_error(sapSchemaInfo("analysis", "unknown"), "type")
  expect_error(sapSchemaInfo("cohort", "unknown"), "type")
  expect_error(sapSchemaInfo("study", "unknown"), "type")
  expect_error(sapSchemaInfo("analysis", sapSchemaVersion = "unknown"), "sapSchemaVersion")
  expect_error(sapSchemaInfo("unknown"), "component")
})

test_that("modification metadata and validation use the selected schema version", {
  current <- currentSapSchemaVersion()
  previous <- "0.0.1"
  types <- OmopSap:::sapTypes
  schemas <- OmopSap:::sapSchema
  registry <- OmopSap:::sapComponentRegistry
  types[[previous]] <- dplyr::bind_rows(
    types[[current]],
    dplyr::tibble(object = "data_source_modification", type_id = "old_filter", label = "Old filter")
  )
  schemas[[previous]] <- schemas[[current]]
  schemas[[previous]][["omop_sap_data_source_modification"]] <- dplyr::bind_rows(
    schemas[[current]][["omop_sap_data_source_modification"]],
    dplyr::tibble(type = "old_filter", parameter = "value", value = "character1", description = "Value.")
  )
  registry[[previous]] <- registry[[current]]
  local_mocked_bindings(sapTypes = types, sapSchema = schemas, sapComponentRegistry = registry, .package = "OmopSap")

  expect_true("old_filter" %in% sapSchemaInfo("data_source_modification", sapSchemaVersion = previous)$type_id)
  expect_false("old_filter" %in% sapSchemaInfo("data_source_modification", sapSchemaVersion = current)$type_id)
  expect_true("value" %in% sapSchemaInfo("data_source_modification", "old_filter", previous)$argument)
  modification <- list(data_source_modification_type = "old_filter", value = "x")
  expect_identical(newSapDataSourceModification(modification, previous)[[1]]$value, "x")
  expect_identical(OmopSap:::validateModifications(modification, "x", NULL, previous)[[1]]$value, "x")
  expect_error(newSapDataSourceModification(modification, current), "modificationType")
})
