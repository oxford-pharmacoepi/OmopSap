reviewUi <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    shiny::h3("Review"),
    shiny::p("Review the plan and download it as JSON, Word, HTML or Markdown."),
    shiny::uiOutput(ns("problems")),
    shiny::div(
      class = "d-flex flex-wrap gap-2 my-3",
      shiny::downloadButton(ns("jsonDownload"), "Download JSON"),
      shiny::downloadButton(ns("wordDownload"), "Download Word"),
      shiny::downloadButton(ns("htmlDownload"), "Download HTML"),
      shiny::downloadButton(ns("markdownDownload"), "Download Markdown"),
      shiny::actionButton(ns("refresh"), "Refresh preview", class = "btn btn-primary")
    ),
    bslib::navset_tab(
      bslib::nav_panel("Document preview", shiny::uiOutput(ns("preview"))),
      bslib::nav_panel("JSON", shiny::verbatimTextOutput(ns("json")))
    )
  )
}

reviewServer <- function(id, sap) {
  shiny::moduleServer(id, \(input, output, session) {
    jsonText <- shiny::reactive({
      shiny::req(sap())
      directory <- tempfile("sap-json-")
      dir.create(directory)
      on.exit(unlink(directory, recursive = TRUE))
      path <- OmopSap::exportSap(sap(), path = directory, validation = "none")
      paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
    })

    output$problems <- shiny::renderUI({
      if (is.null(sap())) {
        return(shiny::div(class = "alert alert-warning", "Complete the required fields to review the SAP."))
      }
      problems <- OmopSap::checkSap(sap(), validation = "silent")
      if (nrow(problems) == 0) return(NULL)
      shiny::div(
        class = "alert alert-warning",
        shiny::strong("References needing attention"),
        shiny::tags$ul(purrr::map(problems$message, shiny::tags$li))
      )
    })

    output$json <- shiny::renderText(jsonText())
    output$jsonDownload <- shiny::downloadHandler(
      filename = \() {
        shiny::req(sap())
        paste0(OmopSap:::sapFileName(sap()), ".json")
      },
      content = \(file) writeLines(jsonText(), file, useBytes = TRUE)
    )

    previewPath <- shiny::reactiveVal(NULL)
    previewPrefix <- shiny::reactiveVal(NULL)
    previewDirectory <- NULL
    clearPreview <- function() {
      prefix <- shiny::isolate(previewPrefix())
      if (!is.null(prefix)) shiny::removeResourcePath(prefix)
      if (!is.null(previewDirectory)) unlink(previewDirectory, recursive = TRUE)
      previewDirectory <<- NULL
      previewPrefix(NULL)
      previewPath(NULL)
    }
    session$onSessionEnded(clearPreview)
    shiny::observeEvent(sap(), clearPreview(), ignoreInit = TRUE, ignoreNULL = FALSE)
    shiny::observeEvent(input$refresh, {
      shiny::req(sap())
      clearPreview()
      directory <- tempfile("sap-preview-")
      dir.create(directory)
      path <- tryCatch({
        path <- OmopSap::exportSap(sap(), path = directory, type = "html", validation = "none")
        prefix <- paste0("sap-preview-", session$token, "-", basename(directory))
        shiny::addResourcePath(prefix, directory)
        previewDirectory <<- directory
        previewPrefix(prefix)
        path
      }, error = \(e) {
        unlink(directory, recursive = TRUE)
        shiny::showNotification(paste("Preview failed:", notificationMessage(e)), type = "error")
        NULL
      })
      previewPath(path)
    })
    output$preview <- shiny::renderUI({
      path <- previewPath()
      if (is.null(path)) return(shiny::p("Click Refresh preview to render the document."))
      prefix <- previewPrefix()
      shiny::tags$iframe(
        src = paste0(prefix, "/", basename(path)),
        sandbox = "allow-scripts",
        style = "width: 100%; height: 80vh; border: 1px solid #ddd;"
      )
    })
    downloadDocument <- function(file, type) {
      shiny::req(sap())
      directory <- tempfile("sap-document-")
      dir.create(directory)
      on.exit(unlink(directory, recursive = TRUE))
      path <- OmopSap::exportSap(sap(), path = directory, type = type, validation = "none")
      if (!file.copy(path, file, overwrite = TRUE)) stop("Failed to copy the document.")
    }
    output$wordDownload <- shiny::downloadHandler(
      filename = \() {
        shiny::req(sap())
        paste0(OmopSap:::sapFileName(sap()), ".docx")
      },
      content = \(file) downloadDocument(file, "docx")
    )
    output$htmlDownload <- shiny::downloadHandler(
      filename = \() {
        shiny::req(sap())
        paste0(OmopSap:::sapFileName(sap()), ".html")
      },
      content = \(file) downloadDocument(file, "html")
    )
    output$markdownDownload <- shiny::downloadHandler(
      filename = \() {
        shiny::req(sap())
        paste0(OmopSap:::sapFileName(sap()), ".md")
      },
      content = \(file) downloadDocument(file, "md")
    )
  })
}
