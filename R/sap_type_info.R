typeParameterInfo <- function(component, version) {
  types <- sapSchemaInfo(component, sapSchemaVersion = version)$type_id
  fields <- purrr::map(types, \(type) {
    parameters <- sapSchemaInfo(component, type, sapSchemaVersion = version)
    if (component == "data_source_modification") {
      parameters <- parameters |>
        dplyr::filter(!.data$argument %in% c("data_source_modification_type", "data_source_name"))
    } else {
      parameters <- parameters |>
        dplyr::filter(.data$type_id %in% .env$type)
    }
    parameters |>
      dplyr::mutate(
        type_id = .env$type,
        argument = gsub("_([a-z])", "\\U\\1", .data$argument, perl = TRUE)
      ) |>
      dplyr::select("type_id", "argument", "type", "default", "description")
  }) |>
    dplyr::bind_rows()

  return(fields)
}
