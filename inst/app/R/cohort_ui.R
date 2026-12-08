cohortTypeLabel <- function(component, type, version) {
  types <- OmopSap::sapSchemaInfo(component, sapSchemaVersion = version)
  label <- types$label[match(type, types$type_id)]
  if (length(label) == 0 || is.na(label)) return(type)
  return(label)
}

cohortFormatValue <- function(value) {
  if (is.null(value) || length(value) == 0) return("")
  if (is.list(value)) {
    return(paste(purrr::map_chr(value, cohortFormatValue), collapse = "; "))
  }
  return(paste(as.character(value), collapse = ", "))
}

cohortFieldSummary <- function(component, type, item, version) {
  fields <- editorFields(component, type, version)
  purrr::map_chr(seq_len(nrow(fields)), \(i) {
    field <- fields[i, , drop = FALSE]
    value <- cohortFormatValue(item[[field$argument[[1]]]])
    if (!nzchar(value)) return("")
    return(paste0(schemaFieldLabel(field), ": ", value))
  }) |>
    purrr::discard(\(x) !nzchar(x)) |>
    unlist(use.names = FALSE)
}
