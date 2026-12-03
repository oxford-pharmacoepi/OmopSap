# Launch the SAP authoring app

Opens the Shiny application for writing a Statistical Analysis Plan
against the package schema. The app saves each SAP as one JSON file (see
[`exportSap()`](https://oxford-pharmacoepi.github.io/shinySAP/reference/exportSap.md))
in `outputDir`.

## Usage

``` r
runSapApp(
  outputDir = getOption("OmopSap.output_dir", tools::R_user_dir("OmopSap", "data")),
  launch.browser = interactive(),
  ...
)
```

## Arguments

- outputDir:

  Folder the app saves SAPs into. Defaults to a per-user data directory
  (`tools::R_user_dir("OmopSap", "data")`), so SAP files never land in
  the working directory or the package source tree. Also settable
  beforehand with `options(OmopSap.output_dir = )`.

- launch.browser:

  Passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

- ...:

  Further arguments to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html), e.g.
  `port`.

## Value

Whatever [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html)
returns, invisibly.
