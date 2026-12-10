rlang::check_installed("OmopSap", reason = "to run the app.")

sectionUi <- function(id, title, description) {
  shiny::tagList(
    shiny::h3(title),
    shiny::p(description, class = "text-muted"),
    shiny::uiOutput(paste0(id, "_items")),
    shiny::actionButton(paste0(id, "_add"), "Add", class = "btn-primary mt-2"),
    shiny::uiOutput(paste0(id, "_new_editor"))
  )
}

# ui ----
ui <- bslib::page_navbar(
  title = "OmopSap",
  id = "navigation",
  theme = bslib::bs_theme(version = 5),
  header = shiny::tagList(
    shiny::tags$head(
      shiny::tags$script(src = "app.js"),
      shiny::tags$link(rel = "stylesheet", href = "app.css")
    ),
    shiny::div(
      id = "order_announcement",
      class = "visually-hidden",
      `aria-live` = "polite"
    ),
    shiny::uiOutput("save_form")
  ),
  ## study panel ----
  bslib::nav_panel(
    title = "Study",
    shiny::div(
      class = "container py-3",
      shiny::h3("Study"),
      shiny::uiOutput("study_fields"),
      shiny::p("Apply study changes before saving or reviewing the SAP.", class = "text-muted"),
      shiny::div(
        class = "d-flex gap-2 flex-wrap mt-3",
        shiny::actionButton("study_apply", "Apply", class = "btn-primary"),
        shiny::actionButton("study_cancel", "Cancel")
      )
    )
  ),
  ## data sources panel ----
  bslib::nav_panel(
    title = "Data sources",
    shiny::div(
      class = "container py-3",
      sectionUi(
        id = "source",
        title = "Data sources",
        description = "Describe the data sources used in the study."
      )
    )
  ),
  ## data sources modification panel ----
  bslib::nav_panel(
    title = "Modifications",
    shiny::div(
      class = "container py-3",
      sectionUi(
        id = "modification",
        title = "Data source modifications",
        description = "Drag the handle or use its arrow keys to change the order in which steps are applied."
      )
    )
  ),
  ## codelists panel ----
  bslib::nav_panel(
    title = "Codelists",
    shiny::div(
      class = "container py-3",
      shiny::h3("Codelists"),
      shiny::p(
        paste(
          "Upload codelists, codelists with details or concept set expressions as CSV files",
          "or JSON files containing concept set items (such as ATLAS or omopgenerics exports)."
        ),
        class = "text-muted"
      ),
      shiny::uiOutput("codelist_items"),
      shiny::actionButton("codelist_add", "Upload codelist", class = "btn-primary"),
      shiny::uiOutput("codelist_upload")
    )
  ),
  ## cohorts panel ----
  bslib::nav_panel(
    title = "Cohorts",
    shiny::div(
      class = "container py-3",
      shiny::h3("Cohorts"),
      shiny::p("Open a cohort to define its population and inclusion criteria.", class = "text-muted"),
      shiny::uiOutput("cohort_items"),
      shiny::actionButton("cohort_add", "Add cohort", class = "btn-primary mb-3"),
      shiny::uiOutput("cohort_new_editor")
    )
  ),
  ## analyses panel ----
  bslib::nav_panel(
    title = "Analyses",
    shiny::div(
      class = "container py-3",
      sectionUi(
        id = "analysis",
        title = "Analyses",
        description = "Define the analyses in the plan."
      )
    )
  ),
  ## review panel ----
  bslib::nav_panel(
    title = "Review",
    shiny::div(
      class = "container py-3",
      reviewUi("review")
    )
  ),
  bslib::nav_spacer(),
  ## buttons to export and import ----
  bslib::nav_item(
    shiny::div(
      class = "d-flex gap-2 align-items-center",
      shiny::actionButton("save", "Save", class = "btn-outline-primary"),
      shiny::fileInput("load", NULL, accept = ".json", buttonLabel = "Load SAP", width = "220px"),
      shiny::textOutput("save_status", inline = TRUE)
    )
  )
)

# server ----
server <- function(input, output, session) {
  initialSap <- OmopSap::createSap(OmopSap::createSapStudy(""), validation = "none")
  sap <- shiny::reactiveVal(initialSap)
  studyRevision <- shiny::reactiveVal(0L)
  editor <- shiny::reactiveVal(NULL)
  workingFile <- shiny::reactiveVal(NULL)
  savedAt <- shiny::reactiveVal(NULL)
  pendingRemoval <- shiny::reactiveVal(NULL)
  codelistEditing <- shiny::reactiveVal(NULL)
  codelistUploading <- shiny::reactiveVal(FALSE)
  openCohort <- shiny::reactiveVal(NULL)
  openCodelist <- shiny::reactiveVal(NULL)
  saving <- shiny::reactiveVal(FALSE)
  orderState <- new.env(parent = emptyenv())
  orderState$counter <- 0L
  selectedItems <- shiny::reactiveValues()
  saveDir <- shiny::reactiveVal(getOption("OmopSap.output_dir", tools::R_user_dir("OmopSap", "data")))

  output$study_fields <- shiny::renderUI({
    studyRevision()
    value <- shiny::isolate(sap())
    fields <- editorFields("study", NULL, value$sap_schema_version)
    editorUiFields(fields, unclass(value$study), editorChoices(value), prefix = "study_field_")
  })

  shiny::observeEvent(input$study_apply, {
    tryCatch(
      {
        value <- sap()
        fields <- editorFields("study", NULL, value$sap_schema_version)
        values <- editorValues(fields, input, unclass(value$study), prefix = "study_field_")
        sap(editorSave(value, "study", NULL, NULL, NULL, values))
        studyRevision(studyRevision() + 1L)
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
  })
  shiny::observeEvent(input$study_cancel, studyRevision(studyRevision() + 1L))

  itemChoices <- function(component, value) {
    if (component == "source") {
      return(names(value$data_sources))
    }
    if (component == "codelist") {
      return(names(value$codelists))
    }
    if (component == "cohort") {
      return(names(value$cohorts))
    }
    if (component == "analysis") {
      return(names(value$analyses))
    }
    return(character())
  }

  isEditing <- function(component, key = NULL) {
    state <- editor()
    !is.null(state) && identical(state$component, component) && identical(state$key, key)
  }

  itemButton <- function(component, key, label) {
    expanded <- if (component == "cohort") identical(openCohort(), key) else if (component == "codelist") {
      identical(openCodelist(), key)
    } else isEditing(component, key)
    shiny::tags$button(
      type = "button", class = "btn btn-link text-start p-0 item-open",
      `data-component` = component, `data-key` = key,
      `aria-expanded` = tolower(as.character(expanded)),
      shiny::icon(if (expanded) "chevron-down" else "chevron-right", class = "me-2"),
      label
    )
  }

  orderedItems <- function(component, labels, items, cohort = NULL) {
    values <- as.character(seq_along(items))
    orderState$counter <- orderState$counter + 1L
    ids <- paste(component, orderState$counter, values, sep = "_")
    orderState[[component]] <- list(ids = ids, items = items, cohort = cohort)
    rows <- purrr::map(seq_along(items), \(i) {
      shiny::tagList(
        shiny::span(
          class = "drag-handle me-2", title = "Drag or use arrow keys to reorder",
          role = "button", tabindex = if (is.null(editor())) "0" else "-1",
          `aria-disabled` = tolower(as.character(!is.null(editor()))),
          `aria-label` = paste("Reorder item", i, "using the up or down arrow keys"),
          shiny::icon("grip-vertical")
        ),
        shiny::div(
          class = "flex-grow-1",
          itemButton(component, values[[i]], labels[[i]]),
          if (isEditing(component, values[[i]])) shiny::uiOutput("editor_panel")
        )
      )
    })
    names(rows) <- ids
    shiny::div(
      class = "sortable-items",
      sortable::rank_list(
        labels = rows, input_id = paste0(component, "_order"),
        options = sortable::sortable_options(
          handle = ".drag-handle", animation = 150, disabled = !is.null(editor())
        )
      )
    )
  }

  for (component in c("source", "codelist", "cohort", "analysis")) {
    local({
      current <- component
      output[[paste0(current, "_items")]] <- shiny::renderUI({
        choices <- itemChoices(current, sap())
        if (length(choices) == 0) return(shiny::p("None added yet.", class = "text-muted"))
        purrr::map(choices, \(key) {
          label <- if (current == "source") {
            paste0(key, " — ", sap()$data_sources[[key]]$administrative_details$data_source_name)
          } else key
          shiny::div(
            class = "border rounded p-3 mb-2",
            itemButton(current, key, shiny::strong(label)),
            if (current == "cohort" && identical(openCohort(), key)) {
              shiny::uiOutput("cohort_detail")
            },
            if (current == "codelist" && identical(openCodelist(), key)) {
              item <- sap()$codelists[[key]]
              shiny::div(
                class = "mt-2",
                shiny::p(paste(gsub("_", " ", item$type), "—", nrow(item$content), "concepts")),
                shiny::div(class = "table-responsive", shiny::tableOutput("codelist_preview")),
                if (nrow(item$content) > 20) shiny::p("Showing the first 20 concepts.", class = "text-muted"),
                shiny::div(class = "d-flex gap-2 flex-wrap",
                  shiny::actionButton("codelist_edit", "Replace"),
                  shiny::actionButton("codelist_duplicate", "Duplicate"),
                  shiny::actionButton("codelist_remove", "Remove")
                ),
                shiny::uiOutput("codelist_confirmation")
              )
            },
            if (current %in% c("source", "analysis") && isEditing(current, key)) {
              shiny::uiOutput("editor_panel")
            }
          )
        })
      })
    })
  }

  output$modification_items <- shiny::renderUI({
    value <- sap()
    items <- unclass(value$data_source_modifications)
    if (!length(items)) return(shiny::p("None added yet.", class = "text-muted"))
    labels <- purrr::imap(items, \(item, i) paste(i, item$data_source_modification_type, sep = ": "))
    orderedItems("modification", labels, items)
  })

  output$codelist_preview <- shiny::renderTable({
    key <- openCodelist()
    if (is.null(key) || !key %in% names(sap()$codelists)) return(NULL)
    utils::head(sap()$codelists[[key]]$content, 20)
  }, striped = TRUE, hover = TRUE)

  output$cohort_detail <- shiny::renderUI({
    value <- sap()
    name <- openCohort()
    if (is.null(name) || !name %in% names(value$cohorts)) return(NULL)
    base <- value$cohorts[[name]]$base_cohort
    type <- cohortTypeLabel("cohort", base$cohort_type, value$sap_schema_version)
    fields <- cohortFieldSummary("cohort", base$cohort_type, base, value$sap_schema_version)
    shiny::div(
      class = "pt-3",
      shiny::p(shiny::strong("Base cohort: "), type),
      if (length(fields)) shiny::tags$ul(class = "text-muted", purrr::map(fields, shiny::tags$li)),
      shiny::div(class = "d-flex gap-2 flex-wrap mb-3",
        shiny::actionButton("cohort_edit", "Edit cohort"),
        shiny::actionButton("cohort_duplicate", "Duplicate cohort"),
        shiny::actionButton("cohort_remove", "Remove cohort")
      ),
      shiny::uiOutput("cohort_confirmation"),
      if (isEditing("cohort", name)) shiny::uiOutput("editor_panel"),
      shiny::h4("Inclusion criteria"),
      shiny::p("Drag the handle or use its arrow keys to change the order in which criteria are applied.",
               class = "text-muted"),
      shiny::uiOutput("inclusion_items"),
      shiny::actionButton("inclusion_add", "Add criterion", class = "btn-primary mt-2"),
      shiny::uiOutput("inclusion_new_editor")
    )
  })

  output$inclusion_items <- shiny::renderUI({
    value <- sap()
    cohort <- openCohort()
    if (is.null(cohort) || !cohort %in% names(value$cohorts)) return(NULL)
    items <- value$cohorts[[cohort]]$inclusions
    if (!length(items)) return(shiny::p("No inclusion criteria added.", class = "text-muted"))
    choices <- purrr::imap(items, \(item, i) {
      label <- cohortTypeLabel("cohort_inclusion", item$inclusion_type, value$sap_schema_version)
      fields <- cohortFieldSummary("inclusion", item$inclusion_type, item, value$sap_schema_version)
      shiny::tagList(
        shiny::strong(paste0(i, ". ", label)),
        if (length(fields)) shiny::span(class = "text-muted ms-2", paste(fields, collapse = " · "))
      )
    })
    orderedItems("inclusion", unname(choices), unclass(items), cohort)
  })

  for (component in c("source", "modification", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      output[[paste0(current, "_new_editor")]] <- shiny::renderUI({
        if (isEditing(current)) shiny::uiOutput("editor_panel")
      })
    })
  }
  validInclusion <- function(value, cohort, key) {
    if (is.null(cohort) || !cohort %in% names(value$cohorts) || is.null(key)) {
      return(FALSE)
    }
    index <- suppressWarnings(as.integer(key))
    return(length(index) == 1 && !is.na(index) && index >= 1 &&
             index <= length(value$cohorts[[cohort]]$inclusions))
  }

  startEditor <- function(component, key = NULL) {
    if (!is.null(editor())) {
      shiny::showNotification("Apply or cancel the current edit first.", type = "warning")
      return()
    }
    value <- sap()
    cohort <- if (component == "inclusion") openCohort() else NULL
    if (component == "inclusion" && (is.null(cohort) || !cohort %in% names(value$cohorts))) {
      shiny::showNotification("Select a cohort first.", type = "warning")
      return()
    }
    if (component == "inclusion" && !is.null(key) && !validInclusion(value, cohort, key)) {
      shiny::showNotification("Select a criterion first.", type = "warning")
      return()
    }
    item <- editorItem(value, component, key, cohort)
    typeField <- switch(component,
                        cohort = "cohort_type",
                        inclusion = "inclusion_type",
                        modification = "data_source_modification_type",
                        analysis = "analysis_type",
                        NULL
    )
    types <- if (!is.null(typeField)) editorTypeInfo(component, value$sap_schema_version) else NULL
    type <- if (!is.null(typeField) && !is.null(item[[typeField]])) item[[typeField]] else NULL
    if (!is.null(typeField) && is.null(type) && nrow(types)) type <- types$type_id[[1]]
    editor(list(
      component = component, key = key, cohort = cohort, values = item,
      originalType = if (is.null(typeField)) NULL else item[[typeField]], initialType = type
    ))
  }

  output$editor_panel <- shiny::renderUI({
    state <- editor()
    shiny::req(state)
    component <- state$component
    key <- state$key
    typeField <- switch(component, cohort = "cohort_type", inclusion = "inclusion_type",
                        modification = "data_source_modification_type", analysis = "analysis_type", NULL)
    types <- if (!is.null(typeField)) editorTypeInfo(component, sap()$sap_schema_version) else NULL
    label <- if (component == "inclusion") "inclusion criterion" else gsub("_", " ", component)
    shiny::div(
      class = "border rounded p-3 my-3 bg-body-tertiary",
      shiny::h5(paste(if (is.null(key) && component != "study") "Add" else "Edit", label)),
      if (component %in% c("cohort", "analysis")) {
        shiny::textInput("editor_name", "Name", value = if (is.null(key)) "" else key, width = "100%")
      },
      if (!is.null(typeField)) {
        shiny::selectInput("editor_type", "Type",
                           choices = stats::setNames(types$type_id, types$label),
                           selected = state$initialType, width = "100%"
        )
      },
      shiny::uiOutput("editor_fields"),
      shiny::div(class = "d-flex gap-2 flex-wrap mt-3",
        shiny::actionButton("editor_save", "Apply", class = "btn-primary"),
        shiny::actionButton("editor_cancel", "Cancel"),
        if (!is.null(key) && component != "cohort") {
          shiny::actionButton(paste0(component, "_duplicate"), "Duplicate")
        },
        if (!is.null(key) && component != "cohort") {
          shiny::actionButton(paste0(component, "_remove"), "Remove")
        }
      ),
      if (!is.null(key) && component != "cohort") {
        shiny::uiOutput(paste0(component, "_confirmation"))
      }
    )
  })

  shiny::observeEvent(input$editor_cancel, editor(NULL))

  shiny::observeEvent(input$item_open, {
    item <- input$item_open
    component <- item$component
    key <- item$key
    if (is.null(component) || is.null(key) || !is.null(editor())) {
      if (!is.null(editor())) shiny::showNotification("Apply or cancel the current edit first.", type = "warning")
      return()
    }
    if (component %in% c("source", "codelist", "cohort", "analysis") &&
        !key %in% itemChoices(component, sap())) return()
    if (component == "modification") {
      index <- suppressWarnings(as.integer(key))
      if (length(index) != 1 || is.na(index) || index < 1 ||
          index > length(sap()$data_source_modifications)) return()
    }
    if (component == "inclusion" && !validInclusion(sap(), openCohort(), key)) return()
    pendingRemoval(NULL)
    if (component == "cohort") {
      openCohort(if (identical(openCohort(), key)) NULL else key)
      selectedItems$cohort <- key
    } else if (component == "codelist") {
      openCodelist(if (identical(openCodelist(), key)) NULL else key)
      selectedItems$codelist <- key
    } else if (component %in% c("source", "modification", "inclusion", "analysis")) {
      selectedItems[[component]] <- key
      startEditor(component, key)
    }
  })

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
        shiny::tagList(
          shiny::h5(gsub("_", " ", section)),
          editorUiFields(selected, original, editorChoices(value))
        )
      }))
    }
    editorUiFields(fields, original, editorChoices(value))
  })

  shiny::observeEvent(input$editor_save, {
    state <- editor()
    shiny::req(state)
    typed <- state$component %in% c("cohort", "inclusion", "modification", "analysis")
    type <- if (typed) input$editor_type else NULL
    tryCatch(
      {
        value <- sap()
        fields <- editorFields(state$component, type, value$sap_schema_version)
        original <- if (!typed || identical(type, state$originalType)) state$values else list()
        values <- editorValues(fields, input, original)
        name <- if (state$component %in% c("cohort", "analysis")) trimws(input$editor_name) else NULL
        value <- editorSave(value, state$component, state$key, name, type, values, state$cohort)
        sap(value)
        if (state$component == "cohort") {
          openCohort(if (is.null(state$key)) NULL else name)
          selectedItems$cohort <- name
        }
        editor(NULL)
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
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
  }

  for (component in c("source", "modification", "codelist", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      output[[paste0(current, "_confirmation")]] <- shiny::renderUI({
        item <- pendingRemoval()
        if (is.null(item) || item$component != current) return(NULL)
        shiny::div(class = "alert alert-warning mt-2",
          shiny::p(paste("Remove", gsub("_", " ", item$component), item$key, "?")),
          shiny::actionButton("confirm_remove", "Remove", class = "btn-danger me-2"),
          shiny::actionButton("cancel_remove", "Cancel")
        )
      })
    })
  }
  shiny::observeEvent(input$cancel_remove, pendingRemoval(NULL))

  shiny::observeEvent(input$confirm_remove, {
    item <- pendingRemoval()
    shiny::req(item)
    tryCatch(
      {
        sap(editorRemove(sap(), item$component, item$key, item$cohort))
        pendingRemoval(NULL)
        editor(NULL)
        if (item$component == "cohort") openCohort(NULL)
        if (item$component == "codelist") openCodelist(NULL)
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
  })

  shiny::observeEvent(input$cohort_edit, startEditor("cohort", openCohort()))
  for (component in c("source", "modification", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      shiny::observeEvent(input[[paste0(current, "_add")]], startEditor(current))
      shiny::observeEvent(input[[paste0(current, "_remove")]], {
        confirmRemoval(current, selectedItems[[current]], openCohort())
      })
    })
  }
  shiny::observeEvent(input$codelist_remove, {
    confirmRemoval("codelist", selectedItems$codelist)
  })
  for (component in c("source", "modification", "codelist", "cohort", "inclusion", "analysis")) {
    local({
      current <- component
      shiny::observeEvent(input[[paste0(current, "_duplicate")]], {
        key <- selectedItems[[current]]
        if (is.null(key) || !nzchar(key)) {
          shiny::showNotification("Select an item first.", type = "warning")
          return()
        }
        value <- sap()
        cohort <- openCohort()
        if (current == "inclusion" && !validInclusion(value, cohort, key)) {
          shiny::showNotification("Select a criterion first.", type = "warning")
          return()
        }
        state <- editor()
        if (!is.null(state)) {
          if (!identical(state$component, current) || !identical(state$key, key)) {
            shiny::showNotification("Apply or cancel the current edit first.", type = "warning")
            return()
          }
          typed <- current %in% c("cohort", "inclusion", "modification", "analysis")
          type <- if (typed) input$editor_type else NULL
          fields <- editorFields(current, type, value$sap_schema_version)
          edited <- tryCatch(editorValues(fields, input, state$values), error = \(e) NULL)
          unchanged <- !is.null(edited) && identical(edited, state$values[fields$argument]) &&
            (!typed || identical(type, state$originalType)) &&
            (!current %in% c("cohort", "analysis") || identical(input$editor_name, key))
          if (!unchanged) {
            shiny::showNotification("Apply or cancel your changes before duplicating.", type = "warning")
            return()
          }
        }
        tryCatch(
          {
            copy <- if (current == "cohort") editorCopyName(key, names(value$cohorts)) else NULL
            sap(editorDuplicate(value, current, key, cohort))
            editor(NULL)
            if (current == "cohort") {
              openCohort(NULL)
              selectedItems$cohort <- copy
            }
          },
          error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
        )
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
            anyDuplicated(order) || !setequal(order, state$ids)) {
          return()
        }
        value <- sap()
        cohort <- openCohort()
        items <- if (current == "modification") {
          unclass(value$data_source_modifications)
        } else {
          if (is.null(cohort) || !cohort %in% names(value$cohorts) ||
              !identical(cohort, state$cohort)) {
            return()
          }
          unclass(value$cohorts[[cohort]]$inclusions)
        }
        if (!identical(items, state$items)) {
          return()
        }
        index <- match(order, state$ids)
        if (identical(index, seq_along(items))) {
          return()
        }
        items <- items[index]
        if (current == "modification") {
          value$data_source_modifications <- OmopSap::newSapDataSourceModification(
            items,
            sapSchemaVersion = value$sap_schema_version
          )
        } else {
          cohorts <- unclass(value$cohorts)
          cohorts[[cohort]]$inclusions <- items
          value$cohorts <- OmopSap::newSapCohort(cohorts, sapSchemaVersion = value$sap_schema_version)
        }
        sap(value)
      })
    })
  }

  uploadCodelist <- function(key = NULL) {
    codelistEditing(key)
    codelistUploading(TRUE)
  }
  output$codelist_upload <- shiny::renderUI({
    if (!codelistUploading()) return(NULL)
    key <- codelistEditing()
    shiny::div(class = "border rounded p-3 my-3 bg-body-tertiary",
      shiny::h5(if (is.null(key)) "Upload codelist" else paste("Replace", key)),
      shiny::fileInput("codelist_file", "Files",
                       accept = c(".csv", ".json"),
                       multiple = is.null(key)
      ),
      shiny::actionButton("codelist_import", "Upload", class = "btn-primary me-2"),
      shiny::actionButton("codelist_cancel", "Cancel")
    )
  })
  shiny::observeEvent(input$codelist_cancel, codelistUploading(FALSE))
  shiny::observeEvent(input$codelist_add, uploadCodelist())
  shiny::observeEvent(input$codelist_edit, {
    key <- selectedItems$codelist
    if (is.null(key) || !nzchar(key)) {
      shiny::showNotification("Select a codelist first.", type = "warning")
      return()
    }
    uploadCodelist(key)
  })
  shiny::observeEvent(input$codelist_import, {
    tryCatch(
      {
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
        codelistUploading(FALSE)
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
  })

  shiny::observeEvent(input$load, {
    tryCatch(
      {
        loaded <- OmopSap::importSap(input$load$datapath, validation = "none")
        editor(NULL)
        pendingRemoval(NULL)
        codelistUploading(FALSE)
        saving(FALSE)
        openCohort(NULL)
        openCodelist(NULL)
        sap(loaded)
        studyRevision(studyRevision() + 1L)
        workingFile(NULL)
        savedAt(NULL)
        shiny::showNotification("SAP loaded. Save to create a working file.", type = "message")
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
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
    tryCatch(
      {
        path <- persist(sap())
        shiny::showNotification(paste("Saved to", path), type = "message")
        saving(FALSE)
      },
      error = \(e) shiny::showNotification(notificationMessage(e), type = "error", duration = 10)
    )
  }
  shiny::observeEvent(input$save, {
    if (!is.null(workingFile())) {
      saveNow()
      return()
    }
    saving(TRUE)
  })
  output$save_form <- shiny::renderUI({
    if (!saving()) return(NULL)
    shiny::div(class = "container border rounded p-3 my-3 bg-body-tertiary",
      shiny::h5("Save SAP"),
      shiny::textInput("save_folder", "Folder", value = saveDir(), width = "100%"),
      shiny::actionButton("save_confirm", "Save", class = "btn-primary me-2"),
      shiny::actionButton("save_cancel", "Cancel")
    )
  })
  shiny::observeEvent(input$save_cancel, saving(FALSE))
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
  shiny::observeEvent(settled(),
                      {
                        value <- settled()
                        study <- value$study
                        empty <- !nzchar(study$study_id) && !nzchar(study$title) &&
                          !length(study$authors) && !nzchar(study$description) &&
                          !length(value$data_sources) && !length(value$data_source_modifications) &&
                          !length(value$codelists) && !length(value$cohorts) && !length(value$analyses)
                        if (empty && is.null(workingFile())) {
                          return()
                        }
                        tryCatch(persist(value), error = \(e) {
                          shiny::showNotification(paste("Autosave failed:", notificationMessage(e)), type = "error", duration = 10)
                        })
                      },
                      ignoreInit = TRUE
  )
  output$save_status <- shiny::renderText({
    if (is.null(savedAt())) {
      return("Not saved")
    }
    paste("Saved", format(savedAt(), "%H:%M:%S"))
  })

  reviewServer("review", shiny::reactive(sap()))
}

# shiny ----
shiny::shinyApp(ui, server)
