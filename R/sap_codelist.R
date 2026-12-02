# Codelists use one path: adapt an upstream object, validate its entries, then
# store a named collection. External classes carry their upstream validation;
# validateCodelistEntry() checks this package's shared fields.

#' Update codelists in a SAP
#'
#' @param sap An `omop_sap` object.
#' @param ... One or more `codelist`, `codelist_with_details`, or
#'   `concept_set_expression` objects created with \pkg{omopgenerics}.
#'   Codelist names come from the objects; names assigned to arguments in `...`
#'   are ignored.
#' @inheritParams validateSap
#'
#' @details
#' Codelists with matching names are replaced in full, and new names are added.
#' Other codelists are preserved. The resulting collection is sorted by name.
#' Duplicate names within the supplied codelists are rejected. Supplying no
#' codelists, or an empty collection, leaves the SAP unchanged.
#' Column types follow the codelist rules described in [createSap()].
#'
#' @return The updated `omop_sap` object. The input objects are unchanged.
#' @seealso [appendCodelist()], [removeCodelist()]
#' @export
#'
#' @examples
#' library(shinySAP)
#' library(omopgenerics)
#'
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   codelists = newCodelist(list(example = 1L))
#' )
#' sap
#'
#' newCodelists <- newCodelist(list(example = c(2L, 3L), another = 4L))
#' newCodelists
#'
#' sap <- sap |>
#'   updateCodelist(newCodelists)
#' sap
#' sap$codelists$example
#'
updateCodelist <- function(sap,
                           ...,
                           validation = "none") {
  # input validation
  validateSapArgument(sap)
  codelists <- prepareCodelists(
    unname(list(...)), call = parent.frame(), version = sap$sap_schema_version
  )

  if (length(codelists) == 0L) {
    return(validateSap(sap, validation = validation))
  }

  # replace matching codelists and add new ones
  updated <- unclass(sap$codelists)
  updated[names(codelists)] <- unclass(codelists)
  sap$codelists <- structure(updated, class = c("omop_sap_codelist", "list"))

  sap <- validateSap(sap, validation = validation)
  return(sap)
}

#' Append codelists to a SAP
#'
#' @inheritParams updateCodelist
#'
#' @details
#' Existing and appended codelists are sorted by name. Duplicate names,
#' including names already present in the SAP, are rejected; use
#' [updateCodelist()] to replace existing codelists. Supplying no codelists,
#' or an empty collection, leaves the SAP unchanged.
#' Column types follow the codelist rules described in [createSap()].
#'
#' @return The updated `omop_sap` object. The input objects are unchanged.
#' @seealso [updateCodelist()], [removeCodelist()]
#' @export
#'
#' @examples
#' library(shinySAP)
#' library(omopgenerics)
#'
#' sap <- createSap(study = createStudySap("EUPAS1000000000"))
#' sap
#'
#' sap <- sap |>
#'   appendCodelist(
#'     newCodelist(list(first = c(1L, 2L))),
#'     newCodelist(list(second = 3L))
#'   )
#' sap
#'
appendCodelist <- function(sap,
                           ...,
                           validation = "none") {
  # input validation
  validateSapArgument(sap)
  codelists <- prepareCodelists(
    unname(list(...)), call = parent.frame(), version = sap$sap_schema_version
  )

  if (length(codelists) == 0L) {
    return(validateSap(sap, validation = validation))
  }

  # combine codelists
  combined <- c(unclass(sap$codelists), unclass(codelists))
  sap$codelists <- structure(combined, class = c("omop_sap_codelist", "list"))

  sap <- validateSap(sap, validation = validation)
  return(sap)
}

#' Remove codelists from a SAP
#'
#' @param sap An `omop_sap` object.
#' @param codelistName Character vector of codelist names to remove,
#'   as listed in `names(sap$codelists)`. Names must not be missing or empty.
#' @inheritParams validateSap
#'
#' @details
#' Unknown names produce an informational message and are skipped. Removing
#' all codelists leaves an empty `omop_sap_codelist` collection. Supplying
#' `character()` reports that no codelists were removed and leaves the SAP unchanged.
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [appendCodelist()], [updateCodelist()]
#' @export
#'
#' @examples
#' library(shinySAP)
#' library(omopgenerics)
#'
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   codelists = newCodelist(list(first = 1L, second = 2L))
#' )
#' sap
#'
#' sap <- sap |>
#'   removeCodelist("first")
#' sap
#'
removeCodelist <- function(sap,
                           codelistName,
                           validation = "none") {
  # input validation
  validateSapArgument(sap)
  omopgenerics::assertCharacter(codelistName, minNumCharacter = 1)
  if (length(codelistName) == 0L) {
    cli::cli_inform(c("!" = "No codelists removed."))
  }

  # remove codelists
  for (name in codelistName) {
    if (!name %in% names(sap$codelists)) {
      cli::cli_inform(c("!" = "{.var {name}} does not exist in sap."))
    } else {
      sap$codelists[[name]] <- NULL
    }
  }

  if (length(sap$codelists) == 0L) {
    sap$codelists <- list()
  }

  sap <- validateSap(sap, validation = validation)
  return(sap)
}

prepareCodelists <- function(codelist,
                             call = parent.frame(),
                             version = currentSapSchemaVersion()) {
  # prepare upstream representations
  if (inherits(codelist, "omop_sap_codelist")) {
    codelist <- unclass(codelist)
  } else if (inherits(codelist, "codelist")) {
    codelist <- prepareCodelist(codelist)
  } else if (inherits(codelist, "codelist_with_details")) {
    codelist <- prepareCodelistWithDetails(codelist)
  } else if (inherits(codelist, "concept_set_expression")) {
    codelist <- prepareConceptSetExpression(codelist)
  } else if (inherits(codelist, "list")) {
    codelist <- unname(codelist) |>
      purrr::map(\(x) prepareCodelists(x, call = call, version = version)) |>
      purrr::list_flatten(name_spec = "{inner}", name_repair = "minimal")
  } else {
    cli::cli_abort(c(x = paste(
      "`codelist` has to be a {.cls codelist}, {.cls codelist_with_details},",
      "or {.cls concept_set_expression} object, or a list containing any",
      "combination of these object types."
    )), call = call)
  }

  # validate and cast shared fields
  validateCodelistNames(codelist, call = call)
  codelist <- codelist |>
    purrr::map(\(entry) {
      entry <- validateCodelistEntry(entry, call = call, version = version)
      entry$content <- castCodelistColumns(entry$content)
      return(entry)
    })

  # sort and add the class
  codelist <- codelist[sort(names(codelist))]
  codelist <- structure(codelist, class = c("omop_sap_codelist", "list"))
  return(codelist)
}

prepareCodelist <- function(x) {
  x |>
    unclass() |>
    purrr::map(\(conceptIds) {
      list(type = "codelist", content = dplyr::tibble(concept_id = conceptIds))
    })
}

prepareCodelistWithDetails <- function(x) {
  x |>
    unclass() |>
    purrr::map(\(content) {
      list(type = "codelist_with_details", content = content)
    })
}

prepareConceptSetExpression <- function(x) {
  x |>
    unclass() |>
    purrr::map(\(content) {
      list(type = "concept_set_expression", content = content)
    })
}

castCodelistColumns <- function(table) {
  dateColumns <- c("valid_start_date", "valid_end_date")
  logicalColumns <- c("excluded", "descendants", "mapped")
  table <- table |>
    dplyr::as_tibble() |>
    dplyr::mutate(
      dplyr::across(dplyr::any_of("concept_id"), as.integer),
      dplyr::across(dplyr::any_of(dateColumns), as.Date),
      dplyr::across(dplyr::any_of(logicalColumns), as.logical),
      dplyr::across(-dplyr::any_of(c("concept_id", dateColumns, logicalColumns)), as.character)
    )
  return(table)
}

validateCodelistNames <- function(x, call = parent.frame()) {
  omopgenerics::assertList(x, call = call)
  if (length(x) > 0L) {
    codelistNames <- names(x)
    if (is.null(codelistNames) || anyNA(codelistNames) || any(!nzchar(codelistNames))) {
      cli::cli_abort(c(x = "Codelists must have non-missing, non-empty names."), call = call)
    }
    duplicates <- codelistNames[duplicated(codelistNames)] |>
      unique() |>
      sort()
    if (length(duplicates) > 0L) {
      cli::cli_abort(c(x = "Duplicated names are not allowed for codelists: {duplicates}."), call = call)
    }
  }
  invisible(x)
}

validateCodelistEntry <- function(x,
                                  call = parent.frame(),
                                  version = currentSapSchemaVersion()) {
  x <- validateInput(x, "omop_sap_codelist", call = call, version = version)

  x <- x |>
    purrr::imap(\(value, field) {
      validateObject(value, "omop_sap_codelist", field, call = call, version = version)
    })

  return(x)
}

#' @export
print.omop_sap_codelist <- function(x, ...) {
  codelistNames <- names(x)
  types <- x |>
    purrr::map_chr("type") |>
    unname()
  codelistTypes <- types |>
    unique() |>
    sort()
  titles <- list(
    codelist = "Codelists",
    codelist_with_details = "Codelists with details",
    concept_set_expression = "Concept set expressions"
  )
  cli_title("OMOP Codelists")
  if (length(codelistNames) == 0) {
    cli::cli_inform(c("i" = "{.emph No codelists included in this study.}"))
  }
  codelistTypes |>
    purrr::walk(\(type) {
      cli::cli_inform(c("*" = "{sum(types == type)} {.emph {titles[[type]]}}:"))
      printNames(codelistNames[types == type])
    })
  invisible(x)
}

printNames <- function(x) {
  width <- cli::console_width()
  widthPerName <- 31
  widthColumn <- 35
  long <- nchar(x) > widthPerName
  x[long] <- paste0(substr(x[long], 1, widthPerName - 3), "...")
  columns <- min(length(x), floor(width / widthColumn))
  if (columns < 2) {
    cat(paste0(" - ", x), sep = "\n")
  } else {
    # exact width of column
    x <- paste0(" - ", x, strrep(" ", pmax(0, widthColumn - 3 - nchar(x))))
    rows <- ceiling(length(x) / columns)
    id <- rep(seq_len(rows), length.out = length(x))
    x <- seq_len(rows) |>
      purrr::map_chr(\(i) trimws(paste0(x[id == i], collapse = ""), which = "right"))
    cat(x, sep = "\n")
  }
  invisible()
}

#' @export
`c.omop_sap_codelist` <- function(...) {
  prepareCodelists(unname(list(...)), call = parent.frame())
}

#' @export
`[[<-.omop_sap_codelist` <- function(x, i, value) {
  omopgenerics::assertCharacter(i, length = 1, minNumCharacter = 1)
  types <- schemaTypes("codelist")
  if (!is.null(value) && !purrr::some(types, \(type) inherits(value, type))) {
    cli::cli_abort(c(
      x = "`value` must be a supported codelist object ({.cls {types}}).",
      i = paste("You can use `omopgenerics::newCodelist()`,",
                "`omopgenerics::newCodelistWithDetails()` or `omopgenerics::newConceptSetExpression()`.")
    ))
  }
  if (!is.null(value)) {
    if (length(value) != 1L) {
      cli::cli_abort("`value` must contain exactly one codelist.")
    }
    value <- prepareCodelists(value)[[1]]
  }
  NextMethod()
}

#' @export
`$<-.omop_sap_codelist` <- function(x, i, value) {
  x[[i]] <- value
  return(x)
}

#' @export
`[<-.omop_sap_codelist` <- function(x, i, value) {
  cli::cli_abort(c(x = "Use `$` or `[[` to add or edit codelists."))
}
