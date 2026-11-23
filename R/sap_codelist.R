#' Update codelists in a SAP
#'
#' @param sap An `omop_sap` object.
#' @param ... One or more `codelist`, `codelist_with_details`, or
#'   `concept_set_expression` objects created with \pkg{omopgenerics}, prepared
#'   `omop_sap_codelist` collections, or lists containing these objects.
#'   Codelist names come from the objects; names assigned to arguments in `...`
#'   are ignored.
#'
#' @details
#' Codelists with matching names are replaced in full, and new names are added.
#' Other codelists are preserved. The resulting collection is sorted by name.
#' Duplicate names within the supplied codelists are rejected. Supplying no
#' codelists, or an empty collection, leaves the SAP unchanged.
#'
#' @return The updated `omop_sap` object. The input objects are unchanged.
#' @seealso [appendCodelist()], [removeCodelist()]
#' @export
#'
#' @examples
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   codelists = omopgenerics::newCodelist(list(example = 1L))
#' )
#' sap <- updateCodelist(sap, omopgenerics::newCodelist(list(
#'   example = c(2L, 3L), another = 4L
#' )))
#' sap$codelists$example$content
#'
updateCodelist <- function(sap,
                          ...) {
  # validate sap
  validateSapArgument(sap)
  codelists <- prepareCodelists(unname(list(...)), call = parent.frame())

  if (length(codelists) == 0L) return(sap)

  # remove existing codelist
  existing <- intersect(names(codelists), names(sap$codelists))
  if (length(existing) > 0L) {
    sap <- removeCodelist(sap, existing)
  }

  # update codelists
  sap <- appendCodelist(sap, codelists)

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
#'
#' @return The updated `omop_sap` object. The input objects are unchanged.
#' @seealso [updateCodelist()], [removeCodelist()]
#' @export
#'
#' @examples
#' sap <- createSap(study = createStudySap("EUPAS1000000000"))
#' sap <- appendCodelist(
#'   sap,
#'   omopgenerics::newCodelist(list(first = c(1L, 2L))),
#'   omopgenerics::newCodelist(list(second = 3L))
#' )
#' names(sap$codelists)
#'
appendCodelist <- function(sap,
                          ...) {
  # validate sap
  validateSapArgument(sap)
  codelists <- prepareCodelists(unname(list(...)), call = parent.frame())

  if (length(codelists) == 0L) return(sap)

  sap$codelists <- c(sap$codelists, codelists)

  return(sap)
}

#' Remove codelists from a SAP
#'
#' @param sap An `omop_sap` object.
#' @param codelistName Non-empty character vector of codelist names to remove,
#'   as listed in `names(sap$codelists)`. Names must not be missing or empty.
#'
#' @details
#' Unknown names produce an informational message and are skipped. Removing
#' all codelists leaves an empty `omop_sap_codelist` collection.
#'
#' @return The updated `omop_sap` object. The input object is unchanged.
#' @seealso [appendCodelist()], [updateCodelist()]
#' @export
#'
#' @examples
#' sap <- createSap(
#'   study = createStudySap("EUPAS1000000000"),
#'   codelists = omopgenerics::newCodelist(list(first = 1L, second = 2L))
#' )
#' sap <- removeCodelist(sap, c("first", "second"))
#' sap$codelists
#'
removeCodelist <- function(sap,
                           codelistName) {
  # validate sap
  validateSapArgument(sap)
  omopgenerics::assertCharacter(codelistName, minNumCharacter = 1)
  if (length(codelistName) == 0L) {
    cli::cli_abort(c(x = "{.arg codelistName} must contain at least one name."))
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

  return(sap)
}

prepareCodelists <- function(codelist, call = parent.frame()) {
  if (inherits(codelist, "omop_sap_codelist")) {
    return(codelist)
  }
  # input check
  msg <- paste(
    "`codelist` has to be a {.cls codelist}, {.cls codelist_with_details},",
    "or {.cls concept_set_expression} object, or a list containing any",
    "combination of these object types."
  )
  if (inherits(codelist, "codelist")) {
    codelist <- prepareCodelist(codelist)
  } else if (inherits(codelist, "codelist_with_details")) {
    codelist <- prepareCodelistWithDetails(codelist)
  } else if (inherits(codelist, "concept_set_expression")) {
    codelist <- prepareConceptSetExpression(codelist)
  } else if (inherits(codelist, "list")) {
    codelist <- codelist |>
      purrr::map(\(x) prepareCodelists(x, call = call)) |>
      purrr::list_flatten(name_repair = "minimal")
    # check names
    dup <- sort(unique(names(codelist)[duplicated(names(codelist))]))
    if (length(dup) > 0) {
      cli::cli_abort(c(x = "Duplicated names are not allowed for codelists: {dup}."), call = call)
    }
  } else {
    cli::cli_abort(c(x = msg), call = call)
  }
  codelist <- codelist[sort(names(codelist))]
  class(codelist) <- c("omop_sap_codelist", "list")
  return(codelist)
}
prepareCodelist <- function(x) {
  names(x) |>
    rlang::set_names() |>
    purrr::map(\(nm) {
      list(
        type = "codelist",
        content = dplyr::tibble(concept_id = x[[nm]])
      )
    })
}
prepareCodelistWithDetails <- function(x) {
  unclass(x) |>
    purrr::map(\(x) {
      list(
        type = "codelist_with_details",
        content = x
      )
    })
}
prepareConceptSetExpression <- function(x) {
  unclass(x) |>
    purrr::map(\(x) {
      list(
        type = "concept_set_expression",
        content = x
      )
    })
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
  omopgenerics::assertCharacter(i, length = 1)
  if (!inherits(value, "codelist") &
      !inherits(value, "codelist_with_details") &
      !inherits(value, "concept_set_expression") &
      !is.null(value)) {
    cli::cli_abort(c(
      x = "`value` must be a {.cls codelist}, {.cls codelist_with_details} or {.cls concept_set_expression} object.",
      i = "You can use `omopgenerics::newCodelist()`, `omopgenerics::newCodelistWithDetails()` or `omopgenerics::newConceptSetExpression()`."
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
