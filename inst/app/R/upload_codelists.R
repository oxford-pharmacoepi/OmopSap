readCodelistFile <- function(path, filename) {
  type <- tolower(tools::file_ext(filename))
  if (!type %in% c("csv", "json")) stop("Choose CSV or JSON files.")
  parseFlag <- function(value, name) {
    if (is.numeric(value) && any(!is.na(value) & !value %in% c(0, 1))) {
      stop(paste("Invalid", name, "value."))
    }
    if (is.character(value)) {
      value[value %in% "0"] <- "FALSE"
      value[value %in% "1"] <- "TRUE"
    }
    value <- as.logical(value)
    if (anyNA(value)) stop(paste("Invalid", name, "value."))
    value
  }

  if (type == "csv") {
    content <- utils::read.csv(path, check.names = FALSE, colClasses = "character") |>
      dplyr::as_tibble()
    names(content) <- omopgenerics::toSnakeCase(names(content))
    flags <- c("excluded", "descendants", "mapped")
    nameColumns <- c("concept_set_expression_name", "codelist_with_details_name", "codelist_name")
    expression <- any(flags %in% names(content)) || "concept_set_expression_name" %in% names(content)
    detailColumns <- setdiff(names(content), c("concept_id", flags, nameColumns))
    details <- length(detailColumns) > 0 || "codelist_with_details_name" %in% names(content)
  } else {
    items <- jsonlite::fromJSON(path)$items
    if (!is.data.frame(items) || !is.data.frame(items$concept)) {
      stop("The JSON file must contain concept set items.")
    }
    content <- dplyr::as_tibble(items$concept)
    names(content) <- omopgenerics::toSnakeCase(names(content))
    if (!"concept_id" %in% names(content) || nrow(content) == 0) {
      stop("The file must contain at least one concept_id.")
    }
    flags <- c("excluded", "descendants", "mapped")
    jsonFlags <- c("isExcluded", "includeDescendants", "includeMapped")
    for (i in seq_along(flags)) {
      value <- if (jsonFlags[[i]] %in% names(items)) items[[jsonFlags[[i]]]] else FALSE
      content[[flags[[i]]]] <- parseFlag(value, jsonFlags[[i]])
    }
    expression <- any(purrr::map_lgl(content[flags], \(x) any(as.logical(x), na.rm = TRUE)))
    detailColumns <- setdiff(names(content), c("concept_id", flags))
    detailColumns <- purrr::keep(detailColumns, \(column) {
      values <- content[[column]]
      any(!is.na(values) & nzchar(trimws(as.character(values))))
    })
    details <- length(detailColumns) > 0
    content <- dplyr::select(content, dplyr::all_of(c("concept_id", flags, detailColumns)))
    nameColumns <- character()
  }

  if (!"concept_id" %in% names(content) || nrow(content) == 0) {
    stop("The file must contain at least one concept_id.")
  }
  namesInFile <- intersect(nameColumns, names(content))
  if (length(namesInFile) > 1) stop("The file has multiple codelist name columns.")
  if (length(namesInFile) == 0) {
    content$codelist_upload_name <- tools::file_path_sans_ext(basename(filename))
    namesInFile <- "codelist_upload_name"
  }
  listNames <- unique(content[[namesInFile]])
  if (anyNA(listNames) || any(!nzchar(trimws(as.character(listNames))))) {
    stop("Codelist names must not be empty.")
  }
  conceptIds <- suppressWarnings(as.numeric(content$concept_id))
  if (anyNA(conceptIds) || any(!is.finite(conceptIds)) ||
      any(conceptIds != trunc(conceptIds)) || any(abs(conceptIds) > .Machine$integer.max)) {
    stop("Concept IDs must be integers.")
  }
  content$concept_id <- as.integer(conceptIds)
  if (expression) {
    for (flag in flags) {
      content[[flag]] <- if (flag %in% names(content)) parseFlag(content[[flag]], flag) else FALSE
    }
  }
  lists <- purrr::map(listNames, \(name) {
    content |>
      dplyr::filter(.data[[namesInFile]] == name) |>
      dplyr::select(-dplyr::all_of(namesInFile))
  }) |>
    stats::setNames(as.character(listNames))

  if (expression) {
    omopgenerics::newConceptSetExpression(lists)
  } else if (details) {
    lists <- purrr::map(lists, \(x) dplyr::select(x, -dplyr::any_of(flags)))
    omopgenerics::newCodelistWithDetails(lists)
  } else {
    omopgenerics::newCodelist(purrr::map(lists, \(x) x$concept_id))
  }
}
