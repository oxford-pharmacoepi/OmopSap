
schemaDirs <- list.dirs(
  path = here::here("data-raw"),
  full.names = TRUE,
  recursive = FALSE
) |>
  purrr::keep(\(x) stringr::str_starts(basename(x), "v"))

schemaVersions <- stringr::str_remove(basename(schemaDirs), "^v")

sapSchema <- purrr::map(schemaDirs, \(dir) {
  list(
    omop_sap_study = readr::read_csv(
      file = file.path(dir, "study.csv"),
      col_types = c("argument" = "c", "type" = "c")
    ),
    omop_sap_data_source = readr::read_csv(
      file = file.path(dir, "data_source.csv"),
      col_types = c(
        section = "c", argument = "c", type = "c",
        required = "l", min_characters = "i"
      )
    )
  )
})
names(sapSchema) <- schemaVersions

usethis::use_data(sapSchema, internal = TRUE, overwrite = TRUE)
