
validationOptions <- c("silent", "message", "warning", "error")

#' Title
#'
#' @param sap
#' @param validation
#'
#' @returns
#' @export
#'
#' @examples
checkSap <- function(sap,
                     validation = "message") {
  # input check
  sap <- validateSapArgument(sap)
  omopgenerics::assertChoice(validation, validationOptions, length = 1)

  # find problems
  problems <- sapProblems(sap)

  # report problems
  reportProblems(problems, validation)

  invisible(problems)
}
sapProblems <- function(sap) {
  # check cohorts missing in data source modifications
  # check concepts and cohorts missing in cohorts
  # check concepts and cohorts missing in diagnostics
  # check concepts and cohorts missing in analyses
  dplyr::tibble()
}
reportProblems <- function(problems, validation) {
  if (validation != "silent") {
    if (nrow(problems) == 0) {
      cli::cli_inform(c("v" = "No problems detected in SAP."))
    } else {
      message <- c(paste0(nrow(problems), " problems found:"), problems$message)
      symb <- switch (validation,
        "message" = "i",
        "warning" = "!",
        "error" = "x"
      )
      names(message) <- c(symb, rep("*", nrow(problems)))
      if (validation == "message") {
        cli::cli_inform(message = message)
      } else if (validation == "warning") {
        cli::cli_warn(message = message)
      } else if (validation == "error") {
        cli::cli_abort(message = message)
      }
    }
  }
  return(problems)
}
