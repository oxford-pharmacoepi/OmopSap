rlang::check_installed("OmopSap", reason = "to run the app.")

sectionUi <- function(id, title, description) {
  shiny::tagList(
    shiny::h3(title),
    shiny::p(description, class = "text-muted"),
    shiny::uiOutput(paste0(id, "_items")),
    shiny::div(
      class = "d-flex gap-2 flex-wrap",
      shiny::actionButton(paste0(id, "_add"), "Add", class = "btn-primary"),
      shiny::actionButton(paste0(id, "_edit"), "Edit"),
      shiny::actionButton(paste0(id, "_duplicate"), "Duplicate"),
      shiny::actionButton(paste0(id, "_remove"), "Remove")
    )
  )
}

ui <- bslib::page_navbar(
  title = "OmopSap",
  id = "navigation",
  theme = bslib::bs_theme(version = 5),
  header = shiny::tagList(
    shiny::tags$head(shiny::tags$script(src = "order.js"), shiny::tags$link(rel = "stylesheet", href = "order.css")),
    shiny::div(id = "order_announcement", class = "visually-hidden", `aria-live` = "polite")
  ),
  bslib::nav_panel("Study", shiny::div(class = "container py-3",
    shiny::h3("Study"),
    shiny::uiOutput("study_summary"),
    shiny::actionButton("study_edit", "Edit study", class = "btn-primary")
  )),
  bslib::nav_panel("Data sources", shiny::div(class = "container py-3",
    sectionUi("source", "Data sources", "Describe the data sources used in the study.")
  )),
  bslib::nav_panel("Modifications", shiny::div(class = "container py-3",
    sectionUi("modification", "Data source modifications",
              "Drag the handle or use its arrow keys to change the order in which steps are applied.")
  )),
  bslib::nav_panel("Codelists", shiny::div(class = "container py-3",
    shiny::h3("Codelists"),
    shiny::p(paste("Upload codelists, codelists with details or concept set expressions as CSV files",
                   "or JSON files containing concept set items (such as ATLAS or omopgenerics exports)."),
             class = "text-muted"),
    shiny::uiOutput("codelist_items"),
    shiny::actionButton("codelist_add", "Upload codelist", class = "btn-primary"),
    shiny::actionButton("codelist_edit", "Replace"),
    shiny::actionButton("codelist_duplicate", "Duplicate"),
    shiny::actionButton("codelist_remove", "Remove")
  )),
  bslib::nav_panel("Cohorts", shiny::div(class = "container py-3",
    shiny::h3("Cohorts"),
    shiny::p("Choose a cohort to define its population and inclusion criteria.", class = "text-muted"),
    shiny::uiOutput("cohort_items"),
    shiny::actionButton("cohort_add", "Add cohort", class = "btn-primary mb-3"),
    shiny::conditionalPanel(
      condition = "output.cohort_available === 'yes'",
      bslib::card(
        bslib::card_body(
          shiny::uiOutput("cohort_summary"),
          shiny::div(class = "d-flex gap-2 flex-wrap mb-4",
            shiny::actionButton("cohort_edit", "Edit cohort"),
            shiny::actionButton("cohort_duplicate", "Duplicate cohort"),
            shiny::actionButton("cohort_remove", "Remove cohort")
          ),
          shiny::h4("Inclusion criteria"),
          shiny::p("Drag the handle or use its arrow keys to change the order in which criteria are applied.",
                   class = "text-muted"),
          shiny::uiOutput("inclusion_items"),
          shiny::div(class = "d-flex gap-2 flex-wrap",
            shiny::actionButton("inclusion_add", "Add criterion", class = "btn-primary"),
            shiny::actionButton("inclusion_edit", "Edit"),
            shiny::actionButton("inclusion_duplicate", "Duplicate"),
            shiny::actionButton("inclusion_remove", "Remove")
          )
        )
      )
    )
  )),
  bslib::nav_panel("Analyses", shiny::div(class = "container py-3",
    sectionUi("analysis", "Analyses", "Define the analyses in the plan.")
  )),
  bslib::nav_panel("Review", shiny::div(class = "container py-3", reviewUi("review"))),
  bslib::nav_spacer(),
  bslib::nav_item(shiny::div(class = "d-flex gap-2 align-items-center",
    shiny::actionButton("save", "Save", class = "btn-outline-primary"),
    shiny::fileInput("load", NULL, accept = ".json", buttonLabel = "Load SAP", width = "220px"),
    shiny::textOutput("save_status", inline = TRUE)
  ))
)

server <- function(input, output, session) {
  initialSap <- OmopSap::createSap(OmopSap::createSapStudy(""), validation = "none")
  sap <- shiny::reactiveVal(initialSap)
  editor <- shiny::reactiveVal(NULL)
  workingFile <- shiny::reactiveVal(NULL)
  savedAt <- shiny::reactiveVal(NULL)
  pendingRemoval <- shiny::reactiveVal(NULL)
  codelistEditing <- shiny::reactiveVal(NULL)
  inclusionCohort <- shiny::reactiveVal(NULL)
  orderState <- new.env(parent = emptyenv())
  orderState$counter <- 0L
  saveDir <- shiny::reactiveVal(getOption("OmopSap.output_dir", tools::R_user_dir("OmopSap", "data")))

  output$study_summary <- shiny::renderUI({
    study <- sap()$study
    shiny::tags$dl(
      purrr::imap(unclass(study), \(value, name) {
        shiny::tagList(shiny::tags$dt(gsub("_", " ", name)),
                       shiny::tags$dd(paste(value, collapse = ", ")))
      })
    )
  })

  itemChoices <- function(component, value) {
    if (component == "source") return(names(value$data_sources))
    if (component == "codelist") return(names(value$codelists))
    if (component == "cohort") return(names(value$cohorts))
    if (component == "analysis") return(names(value$analyses))
    return(character())
  }

  orderedItems <- function(component, labels, items, selected, cohort = NULL) {
    values <- as.character(seq_along(items))
    if (is.null(selected) || !selected %in% values) selected <- values[[1]]
    orderState$counter <- orderState$counter + 1L
    ids <- paste(component, orderState$counter, values, sep = "_")
    orderState[[component]] <- list(ids = ids, items = items, cohort = cohort)
    rows <- purrr::map(seq_along(items), \(i) {
      shiny::tagList(
        shiny::span(class = "drag-handle me-2", title = "Drag or use arrow keys to reorder",
                    role = "button", tabindex = "0",
                    `aria-label` = paste("Reorder item", i, "using the up or down arrow keys"),
                    style = "cursor: grab; touch-action: none;", shiny::icon("grip-vertical")),
        shiny::tags$label(
          shiny::tags$input(type = "radio", name = paste0(component, "_selected"),
                            value = values[[i]], checked = if (values[[i]] == selected) "checked"),
          shiny::span(class = "ms-2", labels[[i]])
        )
      )
    })
    names(rows) <- ids
    shiny::div(
      id = paste0(component, "_selected"),
      class = "form-group shiny-input-radiogroup shiny-input-container sortable-items",
      role = "radiogroup", `aria-label` = if (component == "inclusion") "Inclusion criteria" else "Modifications",
      shiny::div(class = "shiny-options-group",
        sortable::rank_list(labels = rows, input_id = paste0(component, "_order"),
                            options = sortable::sortable_options(handle = ".drag-handle", animation = 150))
      )
    )
  }

  for (component in c("source", "codelist", "cohort", "analysis")) {
    local({
      current <- component
      output[[paste0(current, "_items")]] <- shiny::renderUI({
        choices <- itemChoices(current, sap())
        if (length(choices) == 0) return(shiny::p("None added yet.", class = "text-muted"))
        selected <- shiny::isolate(input[[paste0(current, "_selected")]])
        shiny::selectInput(paste0(current, "_selected"), "Select", choices = choices,
                           selected = selected, width = "100%")
      })
    })
  }

  output$modification_items <- shiny::renderUI({
    value <- sap()
    items <- unclass(value$data_source_modifications)
    if (!length(items)) return(shiny::p("None added yet.", class = "text-muted"))
    labels <- purrr::imap(items, \(item, i) paste(i, item$data_source_modification_type, sep = ": "))
    orderedItems("modification", labels, items, shiny::isolate(input$modification_selected))
  })

  output$cohort_available <- shiny::renderText({
    name <- input$cohort_selected
    if (!is.null(name) && name %in% names(sap()$cohorts)) "yes" else "no"
  })
  shiny::outputOptions(output, "cohort_available", suspendWhenHidden = FALSE)

  output$cohort_summary <- shiny::renderUI({
    value <- sap()
    name <- input$cohort_selected
    if (is.null(name) || !name %in% names(value$cohorts)) return(NULL)
    base <- value$cohorts[[name]]$base_cohort
    type <- cohortTypeLabel("cohort", base$cohort_type, value$sap_schema_version)
    fields <- cohortFieldSummary("cohort", base$cohort_type, base, value$sap_schema_version)
    shiny::tagList(
      shiny::h4(name),
      shiny::p(shiny::strong("Base cohort: "), type),
      if (length(fields)) shiny::tags$ul(class = "text-muted", purrr::map(fields, shiny::tags$li))
    )
  })

  output$inclusion_items <- shiny::renderUI({
    value <- sap()
    cohort <- input$cohort_selected
    if (is.null(cohort) || !cohort %in% names(value$cohorts)) return(NULL)
    items <- value$cohorts[[cohort]]$inclusions
    previous <- shiny::isolate(inclusionCohort())
    selected <- if (identical(previous, cohort)) shiny::isolate(input$inclusion_selected) else NULL
    inclusionCohort(cohort)
    if (!length(items)) return(shiny::p("No inclusion criteria added.", class = "text-muted"))
    choices <- purrr::imap(items, \(item, i) {
      label <- cohortTypeLabel("cohort_inclusion", item$inclusion_type, value$sap_schema_version)
      fields <- cohortFieldSummary("inclusion", item$inclusion_type, item, value$sap_schema_version)
      shiny::tagList(
        shiny::strong(paste0(i, ". ", label)),
        if (length(fields)) shiny::span(class = "text-muted ms-2", paste(fields, collapse = " · "))
      )
    })
    choices <- unname(choices)
    orderedItems("inclusion", choices, unclass(items), selected, cohort)
  })

  validInclusion <- function(value, cohort, key) {
    if (is.null(cohort) || !cohort %in% names(value$cohorts) || is.null(key)) return(FALSE)
    index <- suppressWarnings(as.integer(key))
    return(length(index) == 1 && !is.na(index) && index >= 1 &&
             index <= length(value$cohorts[[cohort]]$inclusions))
  }

  startEditor <- function(component, key = NULL) {
    value <- sap()
    cohort <- if (component == "inclusion") input$cohort_selected else NULL
    if (component == "inclusion" && (is.null(cohort) || !cohort %in% names(value$cohorts))) {
      shiny::showNotification("Select a cohort first.", type = "warning")
      return()
    }
    if (component == "inclusion" && !is.null(key) && !validInclusion(value, cohort, key)) {
      shiny::showNotification("Select a criterion first.", type = "warning")
      return()
    }
    item <- editorItem(value, component, key, cohort)
    typeField <- switch(component, cohort = "cohort_type", inclusion = "inclusion_type",
                        modification = "data_source_modification_type", analysis = "analysis_type", NULL)
    types <- if (!is.null(typeField)) editorTypeInfo(component, value$sap_schema_version) else NULL
    type <- if (!is.null(typeField) && !is.null(item[[typeField]])) item[[typeField]] else NULL
    if (!is.null(typeField) && is.null(type) && nrow(types)) type <- types$type_id[[1]]
    editor(list(component = component, key = key, cohort = cohort, values = item,
                originalType = if (is.null(typeField)) NULL else item[[typeField]], initialType = type))
    label <- if (component == "inclusion") "inclusion criterion" else gsub("_", " ", component)
    shiny::showModal(shiny::modalDialog(
      title = paste(if (is.null(key) && component != "study") "Add" else "Edit", label),
      if (component %in% c("cohort", "analysis")) {
        shiny::textInput("editor_name", "Name", value = if (is.null(key)) "" else key, width = "100%")
      },
      if (!is.null(typeField)) {
        shiny::selectInput("editor_type", "Type", choices = stats::setNames(types$type_id, types$label),
                           selected = type, width = "100%")
      },
      shiny::uiOutput("editor_fields"),
      footer = shiny::tagList(shiny::modalButton("Cancel"),
                              shiny::actionButton("editor_save", "Apply", class = "btn-primary")),
      size = "l", easyClose = FALSE
    ))
  }

  output$editor_fields <- shiny::renderUI({
    state <- editor()
    shiny::req(state)
    typed <- state$component %in% c("cohort", "inclusion", "modification", "analysis")
    type <- if (typed) input$editor_type else NULL
    if (typed) shiny::req(type)
    value <- shiny::isolate(sap())
    fields <- editorFields(state$component, type, value$sap_schema_version)
    original <- if (!typed || identical(type, state$originalType)) state$values else list()
    if ("section" %in% names(fields)) {
      return(purrr::map(unique(fields$section), \(section) {
        selected <- fields[fields$section == section, , drop = FALSE]
        shiny::tagList(shiny::h5(gsub("_", " ", section)),
                       editorUiFields(selected, original, editorChoices(value)))
      }))
    }
    editorUiFields(fields, original, editorChoices(value))
  })

  shiny::observeEvent(input$editor_save, {
    state <- editor()
    shiny::req(state)
    typed <- state$component %in% c("cohort", "inclusion", "modification", "analysis")
    type <- if (typed) input$editor_type else NULL
    tryCatch({
      value <- sap()
      fields <- editorFields(state$component, type, value$sap_schema_version)
      original <- if (!typed || identical(type, state$originalType)) state$values else list()
      values <- editorValues(fields, input, original)
      name <- if (state$component %in% c("cohort", "analysis")) trimws(input$editor_name) else NULL
      value <- editorSave(value, state$component, state$key, name, type, values, state$cohort)
      sap(value)
      if (state$component == "cohort") {
        session$onFlushed(\() shiny::updateSelectInput(session, "cohort_selected", selected = name),
                          once = TRUE)
      }
      shiny::removeModal()
      editor(NULL)
    }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
  })

  confirmRemoval <- function(component, key, cohort = NULL) {
    if (is.null(key) || !nzchar(key)) {
      shiny::showNotification("Select an item first.", type = "warning")
      return()
    }
    if (component == "inclusion" && !validInclusion(sap(), cohort, key)) {
      shiny::showNotification("Select a criterion first.", type = "warning")
      return()
    }
    pendingRemoval(list(component = component, key = key, cohort = cohort))
    shiny::showModal(shiny::modalDialog(
      title = "Remove item",
      paste("Remove", gsub("_", " ", component), key, "?"),
      footer = shiny::tagList(shiny::modalButton("Cancel"),
                              shiny::actionButton("confirm_remove", "Remove", class = "btn-danger"))
    ))
  }
  shiny::observeEvent(input$confirm_remove, {
    item <- pendingRemoval()
    shiny::req(item)
    tryCatch({
      sap(editorRemove(sap(), item$component, item$key, item$cohort))
      pendingRemoval(NULL)
      shiny::removeModal()
    }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
  })

  shiny::observeEvent(input$study_edit, startEditor("study"))
  for (component in c("source", "modification", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      shiny::observeEvent(input[[paste0(current, "_add")]], startEditor(current))
      shiny::observeEvent(input[[paste0(current, "_edit")]], {
        key <- input[[paste0(current, "_selected")]]
        if (is.null(key) || !nzchar(key)) {
          shiny::showNotification("Select an item first.", type = "warning")
        } else {
          startEditor(current, key)
        }
      })
      shiny::observeEvent(input[[paste0(current, "_remove")]], {
        confirmRemoval(current, input[[paste0(current, "_selected")]], input$cohort_selected)
      })
    })
  }
  shiny::observeEvent(input$codelist_remove, {
    confirmRemoval("codelist", input$codelist_selected)
  })
  for (component in c("source", "modification", "codelist", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      shiny::observeEvent(input[[paste0(current, "_duplicate")]], {
        key <- input[[paste0(current, "_selected")]]
        if (is.null(key) || !nzchar(key)) {
          shiny::showNotification("Select an item first.", type = "warning")
          return()
        }
        value <- sap()
        cohort <- input$cohort_selected
        if (current == "inclusion" && !validInclusion(value, cohort, key)) {
          shiny::showNotification("Select a criterion first.", type = "warning")
          return()
        }
        tryCatch({
          copy <- if (current == "cohort") editorCopyName(key, names(value$cohorts)) else NULL
          sap(editorDuplicate(value, current, key, cohort))
          if (current == "cohort") {
            session$onFlushed(\() shiny::updateSelectInput(session, "cohort_selected", selected = copy),
                              once = TRUE)
          } else if (current == "inclusion") {
            selected <- as.character(as.integer(key) + 1L)
            session$onFlushed(\() shiny::updateRadioButtons(session, "inclusion_selected", selected = selected),
                              once = TRUE)
          }
        }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
      })
    })
  }

  for (component in c("modification", "inclusion")) {
    local({
      current <- component
      shiny::observeEvent(input[[paste0(current, "_order")]], {
        order <- input[[paste0(current, "_order")]]
        state <- orderState[[current]]
        if (is.null(state) || !is.character(order) || length(order) != length(state$ids) ||
            anyDuplicated(order) || !setequal(order, state$ids)) return()
        value <- sap()
        cohort <- input$cohort_selected
        items <- if (current == "modification") unclass(value$data_source_modifications) else {
          if (is.null(cohort) || !cohort %in% names(value$cohorts) ||
              !identical(cohort, state$cohort)) return()
          unclass(value$cohorts[[cohort]]$inclusions)
        }
        if (!identical(items, state$items)) return()
        index <- match(order, state$ids)
        if (identical(index, seq_along(items))) return()
        selected <- suppressWarnings(as.integer(input[[paste0(current, "_selected")]]))
        items <- items[index]
        if (current == "modification") {
          value$data_source_modifications <- OmopSap::newSapDataSourceModification(
            items, sapSchemaVersion = value$sap_schema_version
          )
        } else {
          cohorts <- unclass(value$cohorts)
          cohorts[[cohort]]$inclusions <- items
          value$cohorts <- OmopSap::newSapCohort(cohorts, sapSchemaVersion = value$sap_schema_version)
        }
        sap(value)
        if (length(selected) == 1 && !is.na(selected) && selected %in% index) {
          newSelected <- as.character(match(selected, index))
          session$onFlushed(\() {
            shiny::updateRadioButtons(session, paste0(current, "_selected"), selected = newSelected)
          }, once = TRUE)
        }
      })
    })
  }

  uploadCodelist <- function(key = NULL) {
    codelistEditing(key)
    shiny::showModal(shiny::modalDialog(
      title = if (is.null(key)) "Upload codelist" else paste("Replace", key),
      shiny::fileInput("codelist_file", "Files", accept = c(".csv", ".json"),
                       multiple = is.null(key)),
      footer = shiny::tagList(shiny::modalButton("Cancel"),
                              shiny::actionButton("codelist_import", "Upload", class = "btn-primary"))
    ))
  }
  shiny::observeEvent(input$codelist_add, uploadCodelist())
  shiny::observeEvent(input$codelist_edit, {
    key <- input$codelist_selected
    if (is.null(key) || !nzchar(key)) {
      shiny::showNotification("Select a codelist first.", type = "warning")
      return()
    }
    uploadCodelist(key)
  })
  shiny::observeEvent(input$codelist_import, {
    tryCatch({
      shiny::req(input$codelist_file)
      files <- dplyr::as_tibble(input$codelist_file)
      content <- purrr::map(seq_len(nrow(files)), \(i) {
        tryCatch(
          readCodelistFile(files$datapath[[i]], files$name[[i]]),
          error = \(e) stop(paste0(files$name[[i]], ": ", conditionMessage(e)), call. = FALSE)
        )
      })
      key <- codelistEditing()
      if (is.null(key)) {
        listNames <- unlist(purrr::map(content, names), use.names = FALSE)
        duplicate <- unique(c(listNames[duplicated(listNames)], intersect(listNames, names(sap()$codelists))))
        if (length(duplicate)) stop(paste("Codelists already exist:", paste(duplicate, collapse = ", ")))
        sap(OmopSap::appendCodelist(sap(), content, validation = "none"))
      } else {
        if (length(content) != 1 || length(content[[1]]) != 1) {
          stop("Choose a file containing one codelist.")
        }
        names(content[[1]]) <- key
        sap(OmopSap::updateCodelist(sap(), content[[1]], validation = "none"))
      }
      codelistEditing(NULL)
      shiny::removeModal()
    }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
  })

  shiny::observeEvent(input$load, {
    tryCatch({
      loaded <- OmopSap::importSap(input$load$datapath, validation = "none")
      inclusionCohort(NULL)
      sap(loaded)
      workingFile(NULL)
      savedAt(NULL)
      shiny::showNotification("SAP loaded. Save to create a working file.", type = "message")
    }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
  })

  persist <- function(value) {
    path <- workingFile()
    if (is.null(path)) {
      dir <- saveDir()
      dir.create(dir, recursive = TRUE, showWarnings = FALSE)
      if (!dir.exists(dir)) stop("Could not create the save folder.")
      id <- gsub("[^[:alnum:]_.-]", "_", value$study$study_id)
      if (!nzchar(id)) id <- "draft"
      version <- gsub(".", "-", value$study$version, fixed = TRUE)
      base <- paste0("sap_", id, "_", version)
      path <- file.path(dir, paste0(base, ".json"))
      suffix <- 1L
      while (file.exists(path)) {
        path <- file.path(dir, paste0(base, "_", suffix, ".json"))
        suffix <- suffix + 1L
      }
    }
    staging <- tempfile("sap_export_")
    dir.create(staging)
    on.exit(unlink(staging, recursive = TRUE), add = TRUE)
    exported <- OmopSap::exportSap(value, path = staging, validation = "none")
    if (!file.copy(exported, path, overwrite = TRUE)) stop("Could not save the SAP.")
    workingFile(path)
    savedAt(Sys.time())
    return(invisible(path))
  }
  saveNow <- function() {
    tryCatch({
      path <- persist(sap())
      shiny::showNotification(paste("Saved to", path), type = "message")
      shiny::removeModal()
    }, error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10))
  }
  shiny::observeEvent(input$save, {
    if (!is.null(workingFile())) {
      saveNow()
      return()
    }
    shiny::showModal(shiny::modalDialog(
      title = "Save SAP",
      shiny::textInput("save_folder", "Folder", value = saveDir(), width = "100%"),
      footer = shiny::tagList(shiny::modalButton("Cancel"),
                              shiny::actionButton("save_confirm", "Save", class = "btn-primary"))
    ))
  })
  shiny::observeEvent(input$save_confirm, {
    folder <- trimws(input$save_folder)
    if (!nzchar(folder)) {
      shiny::showNotification("Enter a folder.", type = "warning")
      return()
    }
    folder <- path.expand(folder)
    if (!grepl("^(/|[A-Za-z]:)", folder)) folder <- file.path(saveDir(), folder)
    saveDir(folder)
    saveNow()
  })
  settled <- shiny::debounce(shiny::reactive(sap()), 2000)
  shiny::observeEvent(settled(), {
    value <- settled()
    study <- value$study
    empty <- !nzchar(study$study_id) && !nzchar(study$title) &&
      !length(study$authors) && !nzchar(study$description) &&
      !length(value$data_sources) && !length(value$data_source_modifications) &&
      !length(value$codelists) && !length(value$cohorts) && !length(value$analyses)
    if (empty && is.null(workingFile())) return()
    tryCatch(persist(value), error = \(e) {
      shiny::showNotification(paste("Autosave failed:", notificationMessage(e)), type = "error", duration = 10)
    })
  }, ignoreInit = TRUE)
  output$save_status <- shiny::renderText({
    if (is.null(savedAt())) return("Not saved")
    paste("Saved", format(savedAt(), "%H:%M:%S"))
  })

  reviewServer("review", shiny::reactive(sap()))
}

shiny::shinyApp(ui, server)
