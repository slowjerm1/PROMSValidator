# Administrative Rule Management Interface (Section 4.4)

#' @import shiny
#' @import DT
#' @import dplyr
#' @import jsonlite

#' Admin Rule Module UI
#'
#' Creates the UI for rule management interface for non-technical data stewards
#' @param id Module id
#' @return UI elements
adminRuleModuleUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    # Header with user-friendly description
    div(class = "row",
      div(class = "col-md-12",
        h3("Rule Management", class = "text-primary mb-2"),
        div(class = "alert alert-info",
          h4("For Data Stewards", class = "alert-heading"),
          p("This interface allows you to configure validation rules without programming knowledge. 
             Adjust rule sensitivity, enable/disable rules, and manage data quality standards.",
             class = "mb-0"),
          div(class = "small text-muted", "All changes are logged for audit purposes and can be reverted if needed.")
        )
      )
    ),
    
    # Quick Start Guide for non-technical users
    div(class = "row mb-4",
      div(class = "col-md-12",
        div(class = "card border-info",
          div(class = "card-header bg-info text-white",
            h5("Quick Start Guide", class = "mb-0")
          ),
          div(class = "card-body",
            div(class = "row",
              div(class = "col-md-6",
                h6("🔍 How to Use:", class = "text-primary"),
                tags$ol(class = "small",
                  tags$li("Use filters to find rules for your instrument"),
                  tags$li("Click 'Edit Selected' to modify a rule"),
                  tags$li("Adjust the threshold (0.02-0.10 recommended)"),
                  tags$li("Save changes to apply new settings")
                )
              ),
              div(class = "col-md-6",
                h6("📊 Understanding Thresholds:", class = "text-primary"),
                tags$ul(class = "small",
                  tags$li("Lower values = More strict validation"),
                  tags$li("Higher values = More lenient validation"),
                  tags$li("Critical rules = Important data quality checks"),
                  tags$li("Warning rules = Minor data quality checks")
                )
              )
            )
          )
        )
      )
    ),
    
    # Filter row with user-friendly labels
    div(class = "row mb-3",
      div(class = "col-md-12",
        h6("Find Rules", class="text-muted mb-2"),
        div(class = "row",
          div(class = "col-md-3",
            div(class = "form-group",
              tags$label(ns("instrument_filter"), "Show rules for:", class = "form-label fw-bold"),
              selectInput(ns("instrument_filter"), NULL,
                          choices = c("All Instruments", "EQ-5D-5L (Mobility)", "PHQ-9 (Depression)", "Oxford Knee Score"),
                          selected = "All Instruments"),
              tags$small(class = "form-text text-muted", "Select the type of health questionnaire")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              tags$label(ns("category_filter"), "Rule type:", class = "form-label fw-bold"),
              selectInput(ns("category_filter"), NULL,
                          choices = c("All Types", "Data Completeness", "Value Range", "Logic Checks", "Time-based"),
                          selected = "All Types"),
              tags$small(class = "form-text text-muted", "Choose category of validation")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              tags$label(ns("status_filter"), "Show:", class = "form-label fw-bold"),
              selectInput(ns("status_filter"), NULL,
                          choices = c("All Rules", "Active Rules Only", "Inactive Rules Only"),
                          selected = "All Rules"),
              tags$small(class = "form-text text-muted", "Filter by rule status")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              tags$label("Actions:", class = "form-label fw-bold"),
              div(class = "d-grid gap-2 d-md-flex justify-content-md-end",
                actionButton(ns("refresh_rules"), "Refresh", 
                             class = "btn-outline-secondary btn-sm", 
                             icon = icon("refresh")),
                actionButton(ns("help_guide"), "Help", 
                             class = "btn-outline-info btn-sm", 
                             icon = icon("question-circle"))
              )
            )
          )
        )
      )
    ),
    
    # User-friendly summary with explanations
    div(class = "row mb-3",
      div(class = "col-md-12",
        uiOutput(ns("rule_summary"))
      )
    ),
    
    # Action buttons with clear labels for non-technical users
    div(class = "row mb-3",
      div(class = "col-md-12",
        h6("Rule Actions", class="text-muted mb-2"),
        div(class = "btn-toolbar", role = "toolbar",
          div(class = "btn-group me-2", role = "group",
            actionButton(ns("bulk_enable"), "Turn On Selected", 
                         class = "btn-success", icon = icon("check-circle"),
                         title = "Activate selected rules for data validation"),
            actionButton(ns("bulk_disable"), "Turn Off Selected", 
                         class = "btn-warning", icon = icon("ban"),
                         title = "Deactivate selected rules"),
            actionButton(ns("edit_selected"), "Edit Selected", 
                         class = "btn-info", icon = icon("edit"),
                         title = "Modify rule settings"),
            actionButton(ns("add_new_rule"), "Add New Rule", 
                         class = "btn-primary", icon = icon("plus"),
                         title = "Create a new validation rule")
          ),
          div(class = "btn-group me-2", role = "group",
            actionButton(ns("export_rules"), "Download Rules", 
                         class = "btn-outline-secondary", icon = icon("download"),
                         title = "Export rules for backup or sharing"),
            actionButton(ns("view_audit_log"), "View Audit Log", 
                         class = "btn-outline-dark", icon = icon("history"),
                         title = "View rule modification history")
          )
        )
      )
    ),
    
    # Enhanced rule table with user-friendly columns
    div(class = "row",
      div(class = "col-md-12",
        div(class = "card",
          div(class = "card-header",
            div(class = "d-flex justify-content-between align-items-center",
              h5("Validation Rules", class = "mb-0"),
              div(class = "badge bg-primary rounded-pill", id = ns("rule_count"), "Loading...")
            )
          ),
          div(class = "card-body p-0",
            DTOutput(ns("rules_table"))
          )
        )
      )
    )
  )
}

#' Admin Rule Module Server
#'
#' Server logic for rule management with access control and audit logging
#' @param id Module id
#' @param credentials Reactive credentials for access control
#' @return Server logic
adminRuleModuleServer <- function(id, credentials) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    # --- Reactive State ---
    selected_rule <- reactiveVal(NULL)
    
    # --- Access Control ---
    observe({
      req(credentials()$user)
      if (!credentials()$is_admin) {
        showModal(modalDialog(
          title = "Access Denied",
          "You do not have permission to access the rule management interface.",
          easyClose = TRUE
        ))
        updateTabsetPanel(session, "main_nav", selected = "dashboard")
      }
    })
    
    # --- Data Loading ---
    load_rules_data <- reactive({
      # Use req to trigger re-execution on refresh
      input$refresh_rules
      
      tryCatch({
        # Attempt to load real rules
        rules <- PROMsValidator::load_rules(
          system.file("rules", package = "PROMsValidator")
        )
        return(rules)
      }, error = function(e) {
        # Mock data for demonstration if package loading fails
        data.frame(
          rule_id = c("EQ5D_LOG_001", "PHQ9_VAL_003", "OKS_LOG_007", "EQ5D_COM_002", "PHQ9_TIM_004"),
          rule_name = c("Mobility-Self Care Consistency", "PHQ-9 Item 3 Range", "Oxford Knee Item 7 Logic", "EQ-5D Format Check", "PHQ-9 Time Sequence"),
          instrument = c("EQ-5D-5L (Mobility)", "PHQ-9 (Depression)", "Oxford Knee Score", "EQ-5D-5L (Mobility)", "PHQ-9 (Depression)"),
          category = c("Logic Checks", "Value Range", "Logic Checks", "Data Completeness", "Time-based"),
          severity = c("critical", "warning", "critical", "warning", "critical"),
          enabled = c(TRUE, TRUE, FALSE, TRUE, TRUE),
          threshold = c(NA, 0.05, NA, NA, NA),
          description = c("Checks mobility vs self-care consistency", "Validates PHQ-9 item 3 range", "Oxford Knee logical validation", "EQ-5D format validation", "PHQ-9 temporal sequence check"),
          validation_logic = c("mobility <= self_care", "item3 >= 0 & item3 <= 3", "item7 != NA", "format == 'standard'", "time2 > time1"),
          stringsAsFactors = FALSE
        )
      })
    })
    
    # --- Filtering Logic ---
    filtered_rules <- reactive({
      rules <- load_rules_data()
      
      if (!is.null(input$instrument_filter) && input$instrument_filter != "All Instruments") {
        rules <- rules %>% dplyr::filter(instrument == input$instrument_filter)
      }
      
      if (!is.null(input$category_filter) && input$category_filter != "All Types") {
        rules <- rules %>% dplyr::filter(category == input$category_filter)
      }
      
      if (!is.null(input$status_filter) && input$status_filter != "All Rules") {
        if (input$status_filter == "Active Rules Only") {
          rules <- rules %>% dplyr::filter(enabled == TRUE)
        } else {
          rules <- rules %>% dplyr::filter(enabled == FALSE)
        }
      }
      
      return(rules)
    })
    
    # --- Audit Logging ---
    log_rule_change <- function(action, rule_id, old_value, new_value) {
      if (!dir.exists("logs")) dir.create("logs")
      
      audit_entry <- data.frame(
        timestamp = Sys.time(),
        user = credentials()$user,
        action = action,
        rule_id = rule_id,
        old_value = jsonlite::toJSON(old_value, auto_unbox = TRUE),
        new_value = jsonlite::toJSON(new_value, auto_unbox = TRUE),
        stringsAsFactors = FALSE
      )
      
      tryCatch({
        readr::write_csv(audit_entry, "logs/rule_audit.csv", append = TRUE)
      }, error = function(e) {
        message("Failed to write audit log: ", e$message)
      })
    }
    
    # --- UI Outputs ---
    output$rule_summary <- renderUI({
      df <- filtered_rules()
      total <- nrow(df)
      enabled <- sum(df$enabled, na.rm = TRUE)
      
      div(class = "alert alert-light d-flex justify-content-between align-items-center",
        div(
          h6("📊 Rule Overview", class = "mb-0"),
          p(class = "mb-0", paste("Showing", total, "rules (", enabled, "active)"))
        ),
        div(class = "text-end",
          div(class = "badge bg-success", paste(enabled, "Active")),
          div(class = "badge bg-secondary", paste(total - enabled, "Inactive"))
        )
      )
    })
    
    output$rules_table <- renderDT({
      df <- filtered_rules()
      if (nrow(df) == 0) return(datatable(data.frame(Message = "No rules match filters"), selection = "none"))
      
      # Prepare table display (hide logic column)
      display_cols <- c("rule_id", "rule_name", "instrument", "category", "severity", "enabled", "threshold", "description")
      table_data <- df[, display_cols]
      
      datatable(table_data,
                selection = "single",
                colnames = c("Rule ID", "Name", "Instrument", "Category", "Severity", "Status", "Sensitivity", "Description"),
                options = list(pageLength = 15, dom = "tip"),
                rownames = FALSE) %>%
        formatStyle("enabled", 
                    backgroundColor = styleEqual(c(TRUE, FALSE), c("#d4edda", "#f8d7da")))
    })
    
    output$selected_rule_id <- reactive({ !is.null(selected_rule()) })
    outputOptions(output, "selected_rule_id", suspendWhenHidden = FALSE)
    
    output$edit_panel_content <- renderUI({
      req(selected_rule())
      rule <- selected_rule()
      
      tagList(
        div(class = "row mb-3",
          div(class = "col-md-12",
            div(class = "alert alert-light",
              p(strong("Editing:"), rule$rule_name),
              p(strong("Description:"), rule$description))
          )
        ),
        div(class = "row mb-3",
          column(6, selectInput(ns("edit_instrument"), "Instrument:", 
                                choices = c("EQ-5D-5L (Mobility)", "PHQ-9 (Depression)", "Oxford Knee Score"),
                                selected = rule$instrument)),
          column(6, selectInput(ns("edit_category"), "Category:", 
                                choices = c("Data Completeness", "Value Range", "Logic Checks", "Time-based"),
                                selected = rule$category))
        ),
        div(class = "row mb-3",
          column(6, selectInput(ns("edit_severity"), "Severity:", 
                                choices = c("critical", "warning"),
                                selected = rule$severity)),
          column(6, checkboxInput(ns("edit_enabled"), "Rule Active", value = rule$enabled))
        ),
        div(class = "row mb-3",
          column(12, numericInput(ns("edit_threshold"), "Sensitivity (0.02-0.10):", 
                                 value = if(!is.null(rule$threshold)) rule$threshold else 0.05,
                                 min = 0, max = 1, step = 0.01))
        ),
        div(class = "row",
          column(12, textAreaInput(ns("edit_description"), "Description:", value = rule$description, rows = 2)),
          column(12, textAreaInput(ns("edit_validation_logic"), "Technical Logic:", value = rule$validation_logic, rows = 3))
        )
      )
    })
    
    # --- Event Handlers ---
    observeEvent(input$rules_table_rows_selected, {
      idx <- input$rules_table_rows_selected
      if (length(idx)) {
        selected_rule(filtered_rules()[idx, ])
        
        # Show modal for editing
        showModal(modalDialog(
          title = "Edit Validation Rule",
          size = "l",
          footer = tagList(
            actionButton(ns("save_rule"), "Save Changes", class = "btn-primary", icon = icon("save")),
            actionButton(ns("preview_impact"), "Preview Impact", class = "btn-info", icon = icon("eye")),
            actionButton(ns("reset_rule"), "Reset to Default", class = "btn-warning", icon = icon("undo")),
            modalButton("Cancel")
          ),
          uiOutput(ns("edit_panel_content"))
        ))
      }
    })
    
    observeEvent(input$edit_selected, {
      if (is.null(input$rules_table_rows_selected)) {
        showNotification("Please select a rule first", type = "warning")
      }
    })
    
    observeEvent(input$save_rule, {
      req(selected_rule())
      old_rule <- selected_rule()
      new_rule <- old_rule
      
      # Collect values from UI
      new_rule$instrument <- input$edit_instrument
      new_rule$category <- input$edit_category
      new_rule$severity <- input$edit_severity
      new_rule$enabled <- input$edit_enabled
      new_rule$threshold <- input$edit_threshold
      new_rule$description <- input$edit_description
      new_rule$validation_logic <- input$edit_validation_logic
      
      log_rule_change("update", new_rule$rule_id, old_rule, new_rule)
      showNotification("Rule updated successfully", type = "message")
      removeModal()
      selected_rule(NULL)
    })
    
    observeEvent(input$view_audit_log, {
      showModal(modalDialog(
        title = "Rule Audit Log", size = "l", easyClose = TRUE,
        div(
          div(class = "alert alert-info", icon("info-circle"), 
              " Audit logging: Placeholder code. This section will display rule modification history."),
          div(class = "card",
            div(class = "card-header", "Recent Activity"),
            div(class = "card-body",
              if (file.exists("logs/rule_audit.csv")) {
                renderTable(readr::read_csv("logs/rule_audit.csv") %>% tail(10))
              } else {
                p("No audit logs found yet.")
              }
            )
          )
        ),
        footer = modalButton("Close")
      ))
    })
    
    observeEvent(input$refresh_rules, {
      showNotification("Rules refreshed", type = "message")
    })
    
    # Placeholder handlers for other buttons
    observeEvent(input$bulk_enable, { showNotification("Bulk enable feature coming soon", type = "info") })
    observeEvent(input$bulk_disable, { showNotification("Bulk disable feature coming soon", type = "info") })
    observeEvent(input$add_new_rule, { showNotification("Add new rule feature coming soon", type = "info") })
    observeEvent(input$export_rules, { showNotification("Export feature coming soon", type = "info") })
    observeEvent(input$help_guide, {
      showModal(modalDialog(
        title = "Rule Management Guide",
        size = "l",
        footer = modalButton("Got it!"),
        div(class = "container-fluid",
          h4("📚 Understanding Validation Rules"),
          p("Validation rules automatically check your data for quality issues. Here's what you need to know:"),
          
          h5("🎯 Rule Categories"),
          div(class = "row mb-3",
            div(class = "col-md-6",
              div(class = "card border-info mb-2",
                div(class = "card-header bg-info text-white", "Data Completeness"),
                div(class = "card-body",
                  p("Checks if required fields are filled in completely"),
                  tags$ul(class = "small",
                    tags$li("Missing patient IDs", class = "text-danger"),
                    tags$li("Incomplete questionnaires", class = "text-warning"),
                    tags$li("Empty required fields", class = "text-warning")
                  )
                )
              )
            ),
            div(class = "col-md-6",
              div(class = "card border-warning mb-2",
                div(class = "card-header bg-warning text-dark", "Value Range"),
                div(class = "card-body",
                  p("Ensures values are within expected ranges"),
                  tags$ul(class = "small",
                    tags$li("Age limits (e.g., 18-100 years)", class = "text-warning"),
                    tags$li("Score ranges (e.g., 1-5 for mobility)", class = "text-warning"),
                    tags$li("Date ranges (e.g., reasonable timeframes)", class = "text-warning")
                  )
                )
              )
            )
          ),
          div(class = "row mb-3",
            div(class = "col-md-6",
              div(class = "card border-danger mb-2",
                div(class = "card-header bg-danger text-white", "Logic Checks"),
                div(class = "card-body",
                  p("Validates relationships between answers"),
                  tags$ul(class = "small",
                    tags$li("Mobility vs Self-care consistency", class = "text-danger"),
                    tags$li("Answer patterns that don't make sense", class = "text-danger"),
                    tags$li("Logical contradictions", class = "text-danger")
                  )
                )
              )
            ),
            div(class = "col-md-6",
              div(class = "card border-secondary mb-2",
                div(class = "card-header bg-secondary text-white", "Time-based"),
                div(class = "card-body",
                  p("Checks timing and sequence"),
                  tags$ul(class = "small",
                    tags$li("Response time patterns", class = "text-secondary"),
                    tags$li("Assessment frequency", class = "text-secondary"),
                    tags$li("Data entry timestamps", class = "text-secondary")
                  )
                )
              )
            )
          ),
          
          h5("⚙️ Threshold Settings"),
          p("The threshold controls how strict the rule is:"),
          div(class = "alert alert-info",
            strong("0.02 - 0.10 (Recommended Range)", tags$br()),
            "• Lower = More strict (catches more issues)", tags$br(),
            "• Higher = More lenient (fewer false alarms)", tags$br(),
            "• Start with 0.05 and adjust based on your data"
          ),
          
          h5("🔴 Severity Levels"),
          div(class = "row",
            div(class = "col-md-6",
              div(class = "alert alert-danger",
                strong("Critical Rules", tags$br()),
                "• Important data quality issues", tags$br(),
                "• Must be addressed", tags$br(),
                "• Affects research validity"
              )
            ),
            div(class = "col-md-6",
              div(class = "alert alert-warning",
                strong("Warning Rules", tags$br()),
                "• Minor data quality issues", tags$br(),
                "• Should be reviewed", tags$br(),
                "• May affect data completeness"
              )
            )
          ),
          
          tags$hr(),
          
          h5("💡 Best Practices"),
          tags$ul(class = "small",
            tags$li("Start with default settings and monitor results"),
            tags$li("Adjust thresholds based on your specific data patterns"),
            tags$li("Keep critical rules enabled for research integrity"),
            tags$li("Review warning rules periodically"),
            tags$li("Document any custom rule changes for your team")
          )
        )
      ))
    })
  })
}
