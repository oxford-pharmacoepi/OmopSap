notificationMessage <- function(error) {
  while (inherits(error, "purrr_error_indexed") && !is.null(error$parent)) {
    error <- error$parent
  }
  cli::ansi_strip(conditionMessage(error))
}
