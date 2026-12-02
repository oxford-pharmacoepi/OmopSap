test_that("inclusion constructors apply defaults and preserve supplied order", {
  age <- createSapCohortInclusion("require_age", ageRange = c(18, 65))
  expect_s3_class(age, "omop_sap_cohort_inclusion")
  expect_identical(age[[1]]$index_date, "cohort_start_date")
  expect_false(age[[1]]$at_first)

  sex <- createSapCohortInclusion("require_sex", sex = "Female")
  inclusions <- c(age, sex, age)
  expect_identical(purrr::map_chr(inclusions, "inclusion_type"), c("require_age", "require_sex", "require_age"))
  expect_null(names(inclusions))
  expect_match(paste(capture_messages(print(inclusions)), collapse = "\n"), "require_age")

  raw <- list(
    list(inclusionType = "require_age", ageRange = c(18, 65)),
    list(inclusion_type = "require_sex", sex = "Female")
  )
  expect_identical(newSapCohortInclusion(raw), c(age, sex))
})

test_that("inclusion CRUD uses positions and retains the remaining order", {
  sap <- createSap(
    createSapStudy("EUPAS00000000"),
    cohorts = createSapCohort("population", "denominator", inclusions =
      createSapCohortInclusion("require_age", ageRange = c(18, Inf))),
    validation = "none"
  )
  sex <- createSapCohortInclusion("require_sex", sex = "Female")
  sap <- sap |>
    appendCohortInclusion("population", sex) |>
    appendCohortInclusion("population", createSapCohortInclusion("require_age", ageRange = c(18, 65))) |>
    updateCohortInclusion("population", 1, atFirst = TRUE)
  expect_true(sap$cohorts$population$inclusions[[1]]$at_first)
  expect_identical(sap$cohorts$population$inclusions[[2]]$sex, "Female")

  sap <- updateCohortInclusion(sap, "population", 1, inclusionType = "require_sex", sex = "Male")
  expect_identical(sap$cohorts$population$inclusions[[1]], list(inclusion_type = "require_sex", sex = "Male"))
  sap <- removeCohortInclusion(sap, "population", c(1, 3))
  expect_identical(sap$cohorts$population$inclusions, sex)
  expect_message(unchanged <- removeCohortInclusion(sap, "population", 2), "do not exist")
  expect_identical(unchanged, sap)
  sap <- removeCohortInclusion(sap, "population", 1)
  expect_length(sap$cohorts$population$inclusions, 0)
})

test_that("inclusion collections replace and remove individual positions", {
  age <- createSapCohortInclusion("require_age", ageRange = c(18, Inf))
  sex <- createSapCohortInclusion("require_sex", sex = "Female")
  inclusions <- c(age, sex)
  inclusions[[1]] <- createSapCohortInclusion("require_age", ageRange = c(18, 65), atFirst = TRUE)
  expect_identical(inclusions[[1]]$age_range, c(18, 65))
  expect_true(inclusions[[1]]$at_first)
  inclusions[[1]] <- NULL
  expect_identical(inclusions, sex)
})

test_that("inclusion functions validate required arguments and existing positions", {
  expect_error(createSapCohortInclusion("require_age"), "ageRange")
  expect_error(createSapCohortInclusion("require_age", ageRange = c(65, 18)), "age_range")
  expect_error(createSapCohortInclusion("require_sex", sex = "Both"), "sex")
  sap <- createSap(
    createSapStudy("EUPAS00000000"),
    cohorts = createSapCohort("population", "denominator", inclusions =
      createSapCohortInclusion("require_sex", sex = "Female")),
    validation = "none"
  )
  expect_error(updateCohortInclusion(sap, "population", 2, sex = "Male"), "existing inclusion position")
  expect_error(removeCohortInclusion(sap, "population", 0), "positive whole-number positions")
})
