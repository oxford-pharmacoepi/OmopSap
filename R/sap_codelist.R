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
  validateSapArgument(sap)
  codelists <- prepareCodelists(
    unname(list(...)), call = parent.frame(), version = sap$sap_schema_version
  )

  if (length(codelists) == 0L) return(validateSap(sap, validation = validation))

  updated <- unclass(sap$codelists)
  updated[names(codelists)] <- unclass(codelists)
  sap$codelists <- structure(updated, class = c("omop_sap_codelist", "list"))

  validateSap(sap, validation = validation)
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
  validateSapArgument(sap)
  codelists <- prepareCodelists(
    unname(list(...)), call = parent.frame(), version = sap$sap_schema_version
  )

  if (length(codelists) == 0L) return(validateSap(sap, validation = validation))

  combined <- c(unclass(sap$codelists), unclass(codelists))
  sap$codelists <- structure(combined, class = c("omop_sap_codelist", "list"))

  validateSap(sap, validation = validation)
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
  # validate sap
  validateSapArgument(sap)
  omopgenerics::assertCharacter(codelistName, minNumCharacter = 1)
  if (length(codelistName) == 0L) {
    cli::cli_inform(c("!" = "No codelists removed."))
  }

  for (nm in codelistName) {
    if (!nm %in% names(sap$codelists)) {
      cli::cli_inform(c("!" = "{.var {nm}} does not exist in sap."))
    } else {
      sap$codelists[[nm]] <- NULL
    }
  }

  if (length(sap$codelists) == 0L) {
    sap$codelists <- list()
  }

  validateSap(sap, validation = validation)
}

prepareCodelists <- function(codelist,
                             call = parent.frame(),
                             version = currentSapSchemaVersion()) {
  # Each upstream class has its own adapter; all entries share validation below.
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

  validateCodelistNames(codelist, call = call)
  codelist <- purrr::map(codelist, \(entry) {
    entry <- validateCodelistEntry(entry, call = call, version = version)
    entry$content <- castCodelistColumns(entry$content)
    return(entry)
  })

  codelist <- codelist[sort(names(codelist))]
  structure(codelist, class = c("omop_sap_codelist", "list"))
}

prepareCodelist <- function(x) {
  purrr::map(unclass(x), \(conceptIds) {
    list(type = "codelist", content = dplyr::tibble(concept_id = conceptIds))
  })
}

prepareCodelistWithDetails <- function(x) {
  purrr::map(unclass(x), \(content) {
    list(type = "codelist_with_details", content = content)
  })
}

prepareConceptSetExpression <- function(x) {
  purrr::map(unclass(x), \(content) {
    list(type = "concept_set_expression", content = content)
  })
}

castCodelistColumns <- function(table) {
  purrr::imap(table, \(column, name) {
    switch(
      name,
      concept_id = as.integer(column),
      valid_start_date = as.Date(column),
      valid_end_date = as.Date(column),
      excluded = as.logical(column),
      descendants = as.logical(column),
      mapped = as.logical(column),
      as.character(column)
    )
  }) |>
    dplyr::as_tibble()
}

validateCodelistNames <- function(x, call = parent.frame()) {
  omopgenerics::assertList(x, call = call)
  if (length(x) > 0L) {
    nms <- names(x)
    if (is.null(nms) || anyNA(nms) || any(!nzchar(nms))) {
      cli::cli_abort(c(x = "Codelists must have non-missing, non-empty names."), call = call)
    }
    dup <- sort(unique(nms[duplicated(nms)]))
    if (length(dup) > 0L) {
      cli::cli_abort(c(x = "Duplicated names are not allowed for codelists: {dup}."), call = call)
    }
  }
  invisible(x)
}

validateCodelistEntry <- function(x,
                                  call = parent.frame(),
                                  version = currentSapSchemaVersion()) {
  x <- validateInput(x, "omop_sap_codelist", call = call, version = version)

  for (nm in names(x)) {
    x[nm] <- list(validateObject(
      x[[nm]], "omop_sap_codelist", nm, call = call, version = version
    ))
  }

  x
}

#' @export
print.omop_sap_codelist <- function(x, ...) {
  nms <- names(x)
  types <- unname(purrr::map_chr(x, "type"))
  typs <- sort(unique(types))
  titles <- list(
    codelist = "Codelists",
    codelist_with_details = "Codelists with details",
    concept_set_expression = "Concept set expressions"
  )
  # shorten names
  cli_title("OMOP Codelists")
  if (length(nms) == 0) {
    cli::cli_inform(c("i" = "{.emph No codelists included in this study.}"))
  }
  for (typ in typs) {
    cli::cli_inform(c("*" = "{sum(types == typ)} {.emph {titles[[typ]]}}:"))
    printNames(nms[types == typ])
  }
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
  if (!is.null(value) && !purrr::some(types, function(type) inherits(value, type))) {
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
  x
}

#' @export
`[<-.omop_sap_codelist` <- function(x, i, value) {
  cli::cli_abort(c(x = "Use `$` or `[[` to add or edit codelists."))
}
