# Rebuild from the repository root with source("data-raw/sysdata.R").
# Load remaining versioned CSV schemas and current YAML component definitions.
schemaDirs <- list.dirs("data-raw", full.names = TRUE, recursive = FALSE)
schemaDirs <- schemaDirs[grepl("^v[0-9]", basename(schemaDirs))]
schemaVersions <- sub("^v", "", basename(schemaDirs))
readSchemaCsv <- function(path) {
  fields <- utils::read.csv(path, stringsAsFactors = FALSE, na.strings = "NA", check.names = FALSE)

  # Parse defaults from the package definitions once, when rebuilding metadata.
  if ("default" %in% names(fields)) {
    fields$default <- as.character(fields$default)
    fields$default[fields$default == ""] <- NA_character_
    fields$default_value <- purrr::map(fields$default, function(value) {
      if (is.na(value)) return(NULL)
      return(eval(parse(text = value), envir = baseenv()))
    })
  }

  return(fields)
}
sapComponentRegistry <- stats::setNames(purrr::map(schemaDirs, function(dir) {
  readSchemaCsv(file.path(dir, "schema.csv"))
}), schemaVersions)
sapSchema <- purrr::map(seq_along(schemaDirs), function(index) {
  dir <- schemaDirs[[index]]
  registry <- sapComponentRegistry[[index]]
  fields <- purrr::map(registry$file, function(file) readSchemaCsv(file.path(dir, file)))
  stats::setNames(fields, registry$component)
})
names(sapSchema) <- schemaVersions
sapTypes <- stats::setNames(purrr::map(schemaDirs, function(dir) {
  readSchemaCsv(file.path(dir, "types.csv"))
}), schemaVersions)


cohortDefinition <- yaml::read_yaml(file.path("inst", "cohort.yaml"))
baseCohortDefinition <- yaml::read_yaml(file.path("inst", "base_cohort.yaml"))
baseCohortFiles <- list.files(
  file.path("inst", "base_cohorts"), pattern = "\\.yaml$", full.names = TRUE
)
baseCohortDefinitions <- purrr::map(baseCohortFiles, yaml::read_yaml)
names(baseCohortDefinitions) <- purrr::map_chr(baseCohortDefinitions, "type")
cohortInclusionDefinition <- yaml::read_yaml(file.path("inst", "cohort_inclusion.yaml"))
cohortInclusionFiles <- list.files(
  file.path("inst", "cohort_inclusions"), pattern = "\\.yaml$", full.names = TRUE
)
cohortInclusionDefinitions <- purrr::map(cohortInclusionFiles, yaml::read_yaml)
names(cohortInclusionDefinitions) <- purrr::map_chr(cohortInclusionDefinitions, "type")

dataSourceDefinition <- yaml::read_yaml(file.path("inst", "data_source.yaml"))
studyDefinition <- yaml::read_yaml(file.path("inst", "study.yaml"))
analysisDefinition <- yaml::read_yaml(file.path("inst", "analysis.yaml"))
analysisFiles <- list.files(
  file.path("inst", "analyses"), pattern = "\\.yaml$", full.names = TRUE
)
analysisDefinitions <- purrr::map(analysisFiles, yaml::read_yaml)
names(analysisDefinitions) <- purrr::map_chr(analysisDefinitions, "type")
dataSourceModificationDefinition <- yaml::read_yaml(
  file.path("inst", "data_source_modification.yaml")
)
dataSourceModificationFiles <- list.files(
  file.path("inst", "data_source_modifications"),
  pattern = "\\.yaml$",
  full.names = TRUE
)
dataSourceModificationDefinitions <- purrr::map(dataSourceModificationFiles, yaml::read_yaml)
names(dataSourceModificationDefinitions) <- purrr::map_chr(
  dataSourceModificationDefinitions, "type"
)

usethis::use_data(
  sapSchema,
  sapTypes,
  sapComponentRegistry,
  cohortDefinition,
  baseCohortDefinition,
  baseCohortDefinitions,
  cohortInclusionDefinition,
  cohortInclusionDefinitions,
  dataSourceDefinition,
  studyDefinition,
  analysisDefinition,
  analysisDefinitions,
  dataSourceModificationDefinition,
  dataSourceModificationDefinitions,
  internal = TRUE,
  overwrite = TRUE
)
