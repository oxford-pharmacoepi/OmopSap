test_that("schema version accessors agree with a newly created SAP", {
  versions <- supportedSapSchemaVersions()
  sap <- createSap(createSapStudy("S1"), validation = "none")

  expect_type(versions, "character")
  expect_true(currentSapSchemaVersion() %in% versions)
  expect_identical(sapSchemaVersion(sap), currentSapSchemaVersion())
})

test_that("selecting the current schema preserves the SAP", {
  sap <- createSap(createSapStudy("S1"), validation = "none")

  expect_identical(changeSapSchemaVersion(sap, currentSapSchemaVersion()), sap)
  expect_error(changeSapSchemaVersion(sap, "unsupported"), "sapSchemaVersion")
  expect_error(sapSchemaVersion(list()), "omop_sap")
})
