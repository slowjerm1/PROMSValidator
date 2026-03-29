#' Admin Rule Management Module - UI
adminRuleModuleUI <- function(id) {
  ns <- NS(id)
  tagList(
    fluidRow(
      box(title = "Validation Rule Management", status = "primary", solidHeader = TRUE, width = 12,
          div(style = "display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px;",
              div(
                h4("Active Validation Rules"),
                p("Manage validation rules. Apply changes to activate them in the validation engine.")
              ),
              div(
                actionButton(ns("add_btn"), "Add New Rule", icon = icon("plus"), class = "btn-info"),
                actionButton(ns("edit_btn"), "Edit Rule", icon = icon("edit"), class = "btn-primary", style = "margin-left: 10px;"),
                actionButton(ns("reset_btn"), "Reset Defaults", icon = icon("undo"), class = "btn-warning", style = "margin-left: 10px;"),
                actionButton(ns("apply_btn"), "Apply Changes", icon = icon("check"), class = "btn-success", style = "margin-left: 10px;")
              )
          ),
          DTOutput(ns("rules_table"))
      )
    ),
    uiOutput(ns("rule_details_ui"))
  )
}

#' Admin Rule Management Module - Server
adminRuleModuleServer <- function(id, credentials, shared_rules_data) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    # Internal state
    state <- reactiveValues(
      rules = NULL,
      selected_id = NULL,
      session_id = paste0("session_", sample(10000:99999, 1))
    )
    
    # Sync from global
    observe({
      req(shared_rules_data())
      if (is.null(state$rules)) {
        df <- shared_rules_data()
        if ("rule" %in% names(df)) df <- df[, !names(df) %in% "rule"]
        state$rules <- df
      }
    })
    
    # Helper function to log rule changes
    log_change <- function(action, rule_id, old_value = NULL, new_value = NULL) {
      tryCatch({
        PROMsValidator::log_rule_change(
          action = action,
          rule_id = rule_id,
          old_value = old_value,
          new_value = new_value,
          user = if(!is.null(credentials$user)) credentials$user else "admin",
          session_id = state$session_id
        )
      }, error = function(e) {
        warning("Audit logging failed: ", e$message)
      })
    }
    
    # Table
    output$rules_table <- renderDT({
      req(state$rules)
      df <- state$rules[, c("rule_id", "rule_name", "instrument", "category", "severity", "enabled")]
      datatable(df, selection = 'single', rownames = FALSE, options = list(pageLength = 10))
    })
    
    # Track selection
    observe({
      req(input$rules_table_rows_selected)
      state$selected_id <- state$rules$rule_id[input$rules_table_rows_selected]
    })
    
    # Add Modal
    observeEvent(input$add_btn, {
      showModal(modalDialog(
        title = "Add Rule", size = "l",
        textInput(ns("new_id"), "Rule ID:"),
        textInput(ns("new_name"), "Name:"),
        fluidRow(
          column(4, selectInput(ns("new_inst"), "Instrument:", choices = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score", "General"))),
          column(4, selectInput(ns("new_cat"), "Category:", choices = c("syntactic", "range", "logical", "temporal"))),
          column(4, selectInput(ns("new_sev"), "Severity:", choices = c("critical", "warning")))
        ),
        textAreaInput(ns("new_logic"), "Logic (R):", "data$col > 0", rows = 3),
        textAreaInput(ns("new_msg"), "Message:", rows = 2),
        footer = tagList(modalButton("Cancel"), actionButton(ns("confirm_add"), "Add", class = "btn-primary"))
      ))
    })
    
    observeEvent(input$confirm_add, {
      req(input$new_id, input$new_name, input$new_logic)
      if (input$new_id %in% state$rules$rule_id) {
        showNotification("ID exists!")
        return()
      }
      
      new_row <- data.frame(
        rule_id = input$new_id, rule_name = input$new_name, version = "1.0.0",
        instrument = input$new_inst, category = input$new_cat, severity = input$new_sev,
        description = "", validation_logic = input$new_logic, message = input$new_msg,
        reference = "Manual", enabled = TRUE, threshold = NA, stringsAsFactors = FALSE
      )
      
      # Detect cols
      cols <- unique(gsub("data\\$", "", regmatches(input$new_logic, gregexpr("data\\$[a-zA-Z0-9_]+", input$new_logic))[[1]]))
      if (length(cols) == 0) cols <- "unknown"
      new_row$data_elements <- list(lapply(cols, function(x) list(name = x)))
      
      # Log the rule creation
      log_change("create", input$new_id, NULL, new_row)
      
      state$rules <- dplyr::bind_rows(state$rules, new_row)
      removeModal()
      showNotification("Rule added.")
    })
    
    # Edit Modal
    observeEvent(input$edit_btn, {
      req(state$selected_id)
      
      # Get the selected rule data
      rule <- state$rules[state$rules$rule_id == state$selected_id, ]
      
      showModal(modalDialog(
        title = "Edit Rule", size = "l",
        textInput(ns("edit_id"), "Rule ID:", value = as.character(rule$rule_id)),
        textInput(ns("edit_name"), "Name:", value = as.character(rule$rule_name)),
        fluidRow(
          column(4, selectInput(ns("edit_inst"), "Instrument:", choices = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score", "General"), selected = as.character(rule$instrument))),
          column(4, selectInput(ns("edit_cat"), "Category:", choices = c("syntactic", "range", "logical", "temporal"), selected = as.character(rule$category))),
          column(4, selectInput(ns("edit_sev"), "Severity:", choices = c("critical", "warning"), selected = as.character(rule$severity)))
        ),
        textAreaInput(ns("edit_logic"), "Logic (R):", value = as.character(rule$validation_logic), rows = 3),
        textAreaInput(ns("edit_msg"), "Message:", value = as.character(rule$message), rows = 2),
        footer = tagList(modalButton("Cancel"), actionButton(ns("confirm_edit"), "Save Changes", class = "btn-primary"))
      ))
    })
    
    observeEvent(input$confirm_edit, {
      req(state$selected_id, input$edit_id, input$edit_name, input$edit_logic)
      
      # Get the original rule for logging
      original_rule <- state$rules[state$rules$rule_id == state$selected_id, ]
      
      # Create updated rule
      updated_rule <- data.frame(
        rule_id = input$edit_id, rule_name = input$edit_name, version = "1.0.0",
        instrument = input$edit_inst, category = input$edit_cat, severity = input$edit_sev,
        description = "", validation_logic = input$edit_logic, message = input$edit_msg,
        reference = original_rule$reference, enabled = original_rule$enabled, 
        threshold = original_rule$threshold, stringsAsFactors = FALSE
      )
      
      # Detect cols
      cols <- unique(gsub("data\\$", "", regmatches(input$edit_logic, gregexpr("data\\$[a-zA-Z0-9_]+", input$edit_logic))[[1]]))
      if (length(cols) == 0) cols <- "unknown"
      updated_rule$data_elements <- list(lapply(cols, function(x) list(name = x)))
      
      # Log the rule update
      log_change("update", state$selected_id, original_rule, updated_rule)
      
      # Replace the rule in the data frame
      if (input$edit_id == state$selected_id) {
        # Same ID - update existing row
        idx <- which(state$rules$rule_id == state$selected_id)
        state$rules[idx, ] <- updated_rule
      } else {
        # Different ID - remove old and add new
        state$rules <- state$rules[state$rules$rule_id != state$selected_id, ]
        state$rules <- dplyr::bind_rows(state$rules, updated_rule)
        state$selected_id <- input$edit_id
      }
      
      removeModal()
      showNotification("Rule updated successfully!")
    })
    
    # Details and Actions
    output$rule_details_ui <- renderUI({
      req(state$selected_id)
      rule <- state$rules[state$rules$rule_id == state$selected_id, ]
      
      fluidRow(
        box(title = paste("Rule:", rule$rule_id), width = 12, status = "info", solidHeader = TRUE,
            p(strong("Name:"), rule$rule_name),
            p(strong("Logic:"), code(rule$validation_logic)),
            div(style = "margin-top: 10px;",
                actionButton(ns("toggle_btn"), if(rule$enabled) "Disable" else "Enable", class = if(rule$enabled) "btn-warning" else "btn-success"),
                actionButton(ns("del_btn"), "Delete", class = "btn-danger", style = "margin-left: 5px;")
            )
        )
      )
    })
    
    observeEvent(input$toggle_btn, {
      idx <- which(state$rules$rule_id == state$selected_id)
      old_enabled <- state$rules$enabled[idx]
      new_enabled <- !old_enabled
      
      # Log the toggle action
      log_change("toggle", state$selected_id, 
                 list(enabled = old_enabled), 
                 list(enabled = new_enabled))
      
      state$rules$enabled[idx] <- new_enabled
    })
    
    observeEvent(input$del_btn, {
      idx <- which(state$rules$rule_id == state$selected_id)
      old_rule <- state$rules[idx, ]
      
      # Log the deletion
      log_change("delete", state$selected_id, old_rule, NULL)
      
      state$rules <- state$rules[state$rules$rule_id != state$selected_id, ]
      state$selected_id <- NULL
      showNotification("Rule deleted.")
    })
    
    observeEvent(input$apply_btn, {
      # Log the bulk apply action
      log_change("apply", "bulk_changes", NULL, list(rules_applied = nrow(state$rules)))
      
      shared_rules_data(state$rules)
      showNotification("Changes applied!")
    })
    
    observeEvent(input$reset_btn, {
      rules_path <- system.file("rules", package = "PROMsValidator")
      if (rules_path == "") rules_path <- "inst/rules"
      df <- load_rules(rules_path)
      if ("rule" %in% names(df)) df <- df[, !names(df) %in% "rule"]
      state$rules <- df
      showNotification("Reset to defaults.")
    })
  })
}
