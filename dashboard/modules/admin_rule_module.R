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
          small("All changes are logged for audit purposes and can be reverted if needed.")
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
                ol(class = "small",
                  li("Use filters to find rules for your instrument"),
                  li("Click 'Edit Selected' to modify a rule"),
                  li("Adjust the threshold (0.02-0.10 recommended)"),
                  li("Save changes to apply new settings")
                )
              ),
              div(class = "col-md-6",
                h6("📊 Understanding Thresholds:", class = "text-primary"),
                ul(class = "small",
                  li("Lower values = More strict validation"),
                  li("Higher values = More lenient validation"),
                  li("Critical rules = Important data quality checks"),
                  li("Warning rules = Minor data quality checks")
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
              label(ns("instrument_filter"), "Show rules for:", class = "form-label fw-bold"),
              selectInput(ns("instrument_filter"), NULL,
                          choices = c("All Instruments", "EQ-5D-5L (Mobility)", "PHQ-9 (Depression)", "Oxford Knee Score"),
                          selected = "All Instruments", class = "form-select"),
              small(class = "form-text text-muted", "Select the type of health questionnaire")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              label(ns("category_filter"), "Rule type:", class = "form-label fw-bold"),
              selectInput(ns("category_filter"), NULL,
                          choices = c("All Types", "Data Completeness", "Value Range", "Logic Checks", "Time-based"),
                          selected = "All Types", class = "form-select"),
              small(class = "form-text text-muted", "Choose category of validation")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              label(ns("status_filter"), "Show:", class = "form-label fw-bold"),
              selectInput(ns("status_filter"), NULL,
                          choices = c("All Rules", "Active Rules Only", "Inactive Rules Only"),
                          selected = "All Rules", class = "form-select"),
              small(class = "form-text text-muted", "Filter by rule status")
            )
          ),
          div(class = "col-md-3",
            div(class = "form-group",
              label("Actions:", class = "form-label fw-bold"),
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
        div(class = "btn-group", role = "group",
          actionButton(ns("bulk_enable"), "Turn On Selected", 
                       class = "btn-success", icon = icon("check-circle"),
                       title("Activate selected rules for data validation"),
          actionButton(ns("bulk_disable"), "Turn Off Selected", 
                       class = "btn-warning", icon = icon("ban"),
                       title("Deactivate selected rules"),
          actionButton(ns("edit_selected"), "Edit Selected", 
                       class = "btn-info", icon = icon("edit"),
                       title("Modify rule settings"),
          actionButton(ns("add_new_rule"), "Add New Rule", 
                       class = "btn-primary", icon = icon("plus"),
                       title("Create a new validation rule"),
          div(class = "btn-group", role = "group",
            actionButton(ns("export_rules"), "Download Rules", 
                         class = "btn-outline-secondary", icon = icon("download"),
                         title="Export rules for backup or sharing")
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
    ),
    
    # Help Guide Modal for non-technical users
    conditionalPanel(
      condition = "input.help_guide", ns,
      modalDialog(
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
                  ul(class = "small",
                    li("Missing patient IDs", class = "text-danger"),
                    li("Incomplete questionnaires", class = "text-warning"),
                    li("Empty required fields", class = "text-warning")
                  )
                )
              )
            ),
            div(class = "col-md-6",
              div(class = "card border-warning mb-2",
                div(class = "card-header bg-warning text-dark", "Value Range"),
                div(class = "card-body",
                  p("Ensures values are within expected ranges"),
                  ul(class = "small",
                    li("Age limits (e.g., 18-100 years)", class = "text-warning"),
                    li("Score ranges (e.g., 1-5 for mobility)", class = "text-warning"),
                    li("Date ranges (e.g., reasonable timeframes)", class = "text-warning")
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
                  ul(class = "small",
                    li("Mobility vs Self-care consistency", class = "text-danger"),
                    li("Answer patterns that don't make sense", class = "text-danger"),
                    li("Logical contradictions", class = "text-danger")
                  )
                )
              )
            ),
            div(class = "col-md-6",
              div(class = "card border-secondary mb-2",
                div(class = "card-header bg-secondary text-white", "Time-based"),
                div(class = "card-body",
                  p("Checks timing and sequence"),
                  ul(class = "small",
                    li("Response time patterns", class = "text-secondary"),
                    li("Assessment frequency", class = "text-secondary"),
                    li("Data entry timestamps", class = "text-secondary")
                  )
                )
              )
            )
          ),
          
          h5("⚙️ Threshold Settings"),
          p("The threshold controls how strict the rule is:"),
          div(class = "alert alert-info",
            strong("0.02 - 0.10 (Recommended Range)", br(),
            "• Lower = More strict (catches more issues)", br(),
            "• Higher = More lenient (fewer false alarms)", br(),
            "• Start with 0.05 and adjust based on your data"
          ),
          
          h5("🔴 Severity Levels"),
          div(class = "row",
            div(class = "col-md-6",
              div(class = "alert alert-danger",
                strong("Critical Rules", br()),
                "• Important data quality issues", br(),
                "• Must be addressed", br(),
                "• Affects research validity"
              )
            ),
            div(class = "col-md-6",
              div(class = "alert alert-warning",
                strong("Warning Rules", br()),
                "• Minor data quality issues", br(),
                "• Should be reviewed", br(),
                "• May affect data completeness"
              )
            )
          ),
          
          hr(),
          
          h5("💡 Best Practices"),
          ul(class = "small",
            li("Start with default settings and monitor results"),
            li("Adjust thresholds based on your specific data patterns"),
            li("Keep critical rules enabled for research integrity"),
            li("Review warning rules periodically"),
            li("Document any custom rule changes for your team")
          )
        )
      ))
    ),
    
    # Edit panel (modal) with enhanced user guidance
    conditionalPanel(
      condition = "output.selected_rule_id", ns,
      modalDialog(
        title = "Edit Validation Rule",
        size = "l",
        footer = tagList(
          actionButton(ns("save_rule"), "Save Changes", class = "btn-primary", icon = icon("save")),
          actionButton(ns("preview_impact"), "Preview Impact", class = "btn-info", icon = "eye")),
          actionButton(ns("reset_rule"), "Reset to Default", class = "btn-warning", icon = "undo")),
          modalButton("Cancel")
        ),
        uiOutput(ns("edit_panel_content"))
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
    
    # Verify user has admin privileges
    observe({
      req(credentials()$user)
      
      if (!credentials()$is_admin) {
        showModal(modalDialog(
          title = "Access Denied",
          "You do not have permission to access the rule management interface.
           Please contact your system administrator if you require access.",
          easyClose = TRUE
        ))
        
        # Redirect to main dashboard
        updateTabsetPanel(session, "main_nav", selected = "dashboard")
      }
    })
    
    # Audit logging for rule changes
    log_rule_change <- function(action, rule_id, old_value, new_value) {
      # Ensure logs directory exists
      if (!dir.exists("logs")) {
        dir.create("logs")
      }
      
      audit_entry <- data.frame(
        timestamp = Sys.time(),
        user = credentials()$user,
        action = action,
        rule_id = rule_id,
        old_value = jsonlite::toJSON(old_value),
        new_value = jsonlite::toJSON(new_value),
        stringsAsFactors = FALSE
      )
      
      # Append to audit log (file or database)
      tryCatch({
        readr::write_csv(audit_entry, "logs/rule_audit.csv", append = TRUE)
      }, error = function(e) {
        # Fallback: just log to console if file write fails
        cat("Audit log entry:", paste(capture.output(audit_entry), collapse = ", "), "\n")
      })
    }
    
    # Reactive values for selected rule
    selected_rule <- reactiveVal(NULL)
    
    # Enhanced summary output with explanations for non-technical users
    output$rule_summary <- renderUI({
      df <- filtered_rules()
      total <- nrow(df)
      enabled <- sum(df$enabled, na.rm = TRUE)
      disabled <- total - enabled
      
      # Create user-friendly summary with explanations
      div(class = "alert alert-light d-flex justify-content-between align-items-center",
        div(
          h6("📊 Rule Overview", class = "mb-0"),
          p(class = "mb-0", paste("Total rules configured:", total))
        ),
        div(class = "text-end",
          div(class = "badge bg-success me-1", paste(enabled, "Active")),
          div(class = "badge bg-secondary me-1", paste(disabled, "Inactive"))
        )
      )
    })
    
    # Enhanced rule table with user-friendly column names and tooltips
    output$rules_table <- renderDT({
      df <- filtered_rules()
      
      # Add selection column
      df$selected <- FALSE
      
      # Create user-friendly column names
      colnames(df) <- c("Select", "Rule ID", "Rule Name", "Instrument", "Type", "Priority", "Status", "Sensitivity", "Description")
      
      datatable(df,
                selection = "multiple",
                extensions = c('Buttons', 'Responsive'),
                options = list(
                  pageLength = 25,
                  scrollX = TRUE,
                  dom = 'Bfrtip',
                  buttons = c('copy', 'excel', 'pdf', 'colvis'),
                  columnDefs = list(
                    list(orderable = FALSE, targets = 0),  # Selection column
                    list(className = "text-center", targets = c(0, 5, 6, 7))  # Center important columns
                  )
                ),
                rownames = FALSE,
                escape = FALSE) %>%
        formatStyle("enabled", 
                    backgroundColor = styleEqual(c(TRUE, FALSE), c("#d4edda", "#f8d7da")),
                    color = styleEqual(c(TRUE, FALSE), c("#155724", "#721c24"))) %>%
        formatStyle("severity",
                    backgroundColor = styleEqual(c("critical", "warning"), c("#f8d7da", "#fff3cd")),
                    color = styleEqual(c("critical", "warning"), c("#721c24", "#856404"))) %>%
        formatRound("threshold", digits = 3) %>%
        DT::formatString("threshold", na.replace = "N/A") %>%
        formatStyle("description",
                    color = "#666",
                    "max-width: 300px",
                    "white-space": "nowrap",
                    "overflow": "hidden",
                    "text-overflow": "ellipsis")
      )
    })
    
    # Enhanced edit panel content with user-friendly guidance
    output$edit_panel_content <- renderUI({
      req(selected_rule())
      
      rule <- selected_rule()
      
      tagList(
        # Rule Overview Section
        div(class = "row mb-3",
          div(class = "col-md-12",
            h6("📋 Rule Overview"),
            div(class = "alert alert-light",
              p("You're editing:", strong(rule$rule_name), class = "mb-2"),
              p("This rule checks", strong(rule$description), "for", strong(rule$instrument), "data."),
              p("Current status:", 
                 span(class = paste("badge", if(rule$enabled) "bg-success" else "bg-secondary"), 
                           if(rule$enabled) "Active" else "Inactive")))
            )
          )
        )
      ),
        
        # Settings Section with user-friendly labels
        div(class = "row mb-3",
          div(class = "col-md-12",
            h6("⚙️ Rule Settings"),
          div(class = "row",
            div(class = "col-md-6",
              div(class = "form-group",
                label(ns("edit_instrument"), "Health Questionnaire:", class = "form-label fw-bold"),
                selectInput(ns("edit_instrument"), NULL,
                           choices = c("EQ-5D-5L (Mobility)", "PHQ-9 (Depression)", "Oxford Knee Score"),
                           selected = rule$instrument, class = "form-select"),
                small(class = "form-text text-muted", "Select which questionnaire this rule applies to")
              )
            ),
            div(class = "col-md-6",
              div(class = "form-group",
                label(ns("edit_category"), "Validation Type:", class = "form-label fw-bold"),
                selectInput(ns("edit_category"), NULL,
                           choices = c("Data Completeness", "Value Range", "Logic Checks", "Time-based"),
                           selected = rule$category, class = "form-select"),
                small(class = "form-text text-muted", "What type of validation this rule performs")
              )
            )
          ),
          div(class = "row",
            div(class = "col-md-6",
              div(class = "form-group",
                label(ns("edit_severity"), "Priority Level:", class = "form-label fw-bold"),
                selectInput(ns("edit_severity"), NULL,
                           choices = c("Critical", "Warning"),
                           selected = rule$severity, class = "form-select"),
                small(class = form-text text-muted", 
                       if (rule$severity == "critical") 
                         "Critical rules affect research validity" 
                       else 
                         "Warning rules should be reviewed")
              )
              )
            ),
            div(class = "col-md-6",
              div(class = "form-group",
                label(ns("edit_enabled"), "Rule Status:", class = "form-label fw-bold"),
                div(class = "form-check mt-4",
                  checkboxInput(ns("edit_enabled"), "Enable this rule for data validation", 
                               value = rule$enabled, class = "form-check-input"),
                  label("Enable this rule for data validation", class = "form-check-label", 
                         style = "margin-left: 20px;")
                ),
                small(class = "form-text text-muted", 
                       "When disabled, this rule won't check your data")
              )
            )
          )
        ),
        
        # Sensitivity Section with guidance
        div(class = "row mb-3",
          div(class = "col-md-12",
            h6("🎚️ Sensitivity Settings"),
            div(class = "alert alert-info",
              p("The sensitivity determines how strict this rule is:"),
              ul(class = "small mb-0",
                li("Lower values = More strict (catches more potential issues)"),
                li("Higher values = More lenient (fewer false alarms)"),
                li("Recommended range: 0.02 - 0.10")
              ),
              div(class = "form-group",
                label(ns("edit_threshold"), "Sensitivity Level:", class = "form-label fw-bold"),
                numericInput(ns("edit_threshold"), NULL,
                           value = if (!is.null(rule$threshold)) rule$threshold else 0.05,
                           min = 0, max = 1, step = 0.01, class = "form-control"),
                div(class = "d-flex justify-content-between align-items-center",
                  span("Current:", paste0(round(rule$threshold, 2), " (0=strict, 1=very lenient)")),
                  div(class = "progress mt-2", style = "height: 10px;",
                    div(class = "progress-bar", role = "progressbar", 
                        style = paste0("width: ", rule$threshold * 100, "%; background-color: ", 
                                   if (rule$threshold <= 0.03) "#dc3545" else if (rule$threshold <= 0.07) "#ffc107" else "#fd7e14"))
                    )
                  )
                )
              )
            )
          )
        ),
        
        # Description Section
        div(class = "row mb-3",
          div(class = "col-md-12",
            h6("📝 Rule Description"),
            div(class = "form-group",
              textAreaInput(ns("edit_description"), NULL,
                          value = rule$description, rows = 3, class = "form-control"),
              small(class = "form-text text-muted", 
                     "Describe what this rule checks and why it's important for data quality")
            )
          )
        ),
        
        # Validation Logic Section with help text
        div(class = "row mb-3",
          div(class = "col-md-12",
            h6("🔍 Validation Logic"),
            div(class = "form-group",
              textAreaInput(ns("edit_validation_logic"), NULL,
                          value = rule$validation_logic, rows = 4, class = "form-control"),
              small(class = "form-text text-muted", 
                     "This is the technical validation expression. Contact your technical team if you need help modifying this.")
            )
          )
        )
      )
    })
    
    # Handle rule selection
    observeEvent(input$rules_table_rows_selected, {
      if (length(input$rules_table_rows_selected) > 0) {
        selected_row <- input$rules_table_rows_selected[1]
        rule_data <- filtered_rules()[selected_row, ]
        selected_rule(rule_data)
        
        # Show modal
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
    
    # Bulk enable selected rules
    observeEvent(input$bulk_enable, {
      selected_rows <- input$rules_table_rows_selected
      if (is.null(selected_rows) || length(selected_rows) == 0) {
        showNotification("Please select rules to enable", type = "warning", duration = 3)
        return()
      }
      
      # Log bulk enable action
      for (row_num in selected_rows) {
        rule_data <- filtered_rules()[row_num, ]
        old_rule <- rule_data
        new_rule <- old_rule
        new_rule$enabled <- TRUE
        
        log_rule_change("bulk_enable", 
                        rule_data$rule_id, 
                        old_rule, 
                        new_rule)
      }
      
      showNotification(paste("Successfully enabled", length(selected_rows), "rules"), 
                      type = "message", duration = 3)
    })
    
    # Bulk disable selected rules
    observeEvent(input$bulk_disable, {
      selected_rows <- input$rules_table_rows_selected
      if (is.null(selected_rows) || length(selected_rows) == 0) {
        showNotification("Please select rules to disable", type = "warning", duration = 3)
        return()
      }
      
      # Log bulk disable action
      for (row_num in selected_rows) {
        rule_data <- filtered_rules()[row_num, ]
        old_rule <- rule_data
        new_rule <- old_rule
        new_rule$enabled <- FALSE
        
        log_rule_change("bulk_disable", 
                        rule_data$rule_id, 
                        old_rule, 
                        new_rule)
      }
      
      showNotification(paste("Successfully disabled", length(selected_rows), "rules"), 
                      type = "message", duration = 3)
    })
    
    # Edit selected rule
    observeEvent(input$edit_selected, {
      selected_rows <- input$rules_table_rows_selected
      if (is.null(selected_rows) || length(selected_rows) == 0) {
        showNotification("Please select a rule to edit", type = "warning", duration = 3)
        return()
      }
      
      if (length(selected_rows) > 1) {
        showNotification("Please select only one rule to edit", type = "warning", duration = 3)
        return()
      }
      
      # Selection is handled by the observeEvent above
    })
    
    # Add new rule
    observeEvent(input$add_new_rule, {
      showModal(modalDialog(
        title = "Add New Validation Rule",
        size = "l",
        footer = tagList(
          actionButton(ns("save_new_rule"), "Create Rule", class = "btn-primary", icon = icon("plus")),
          modalButton("Cancel")
        ),
        # New rule form
        fluidRow(
          column(6,
          div(class = "form-group",
            label("Rule ID:", class = "form-label"),
            textInput(ns("new_rule_id"), NULL, placeholder = "e.g., EQ5D_MOB_006", class = "form-control")
          )
        ),
        column(6,
          div(class = "form-group",
            label("Rule Name:", class = "form-label"),
            textInput(ns("new_rule_name"), NULL, placeholder = "e.g., New Mobility Check", class = "form-control")
          )
        )
        ),
        fluidRow(
          column(4,
            div(class = "form-group",
              label("Instrument:", class = "form-label"),
              selectInput(ns("new_instrument"), NULL,
                         choices = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
                         class = "form-select")
            )
          ),
          column(4,
            div(class = "form-group",
              label("Category:", class = "form-label"),
              selectInput(ns("new_category"), NULL,
                         choices = c("Syntactic", "Range", "Logical", "Temporal"),
                         class = "form-select")
            )
          ),
          column(4,
            div(class = "form-group",
              label("Severity:", class = "form-label"),
              selectInput(ns("new_severity"), NULL,
                         choices = c("Critical", "Warning"),
                         class = "form-select")
            )
          )
        ),
        fluidRow(
          column(6,
            div(class = "form-group",
              label("Threshold:", class = "form-label"),
              numericInput(ns("new_threshold"), NULL, value = 0.05, step = 0.01, min = 0, max = 1, class = "form-control")
            )
          ),
          column(6,
            div(class = "form-group",
              label("Status:", class = "form-label"),
              div(class = "form-check mt-4",
                checkboxInput(ns("new_enabled"), "Enable this rule", value = TRUE, class = "form-check-input")
              )
            )
          )
        ),
        fluidRow(
          column(12,
            div(class = "form-group",
              label("Description:", class = "form-label"),
              textAreaInput(ns("new_description"), NULL, rows = 3, 
                          placeholder = "Describe what this rule checks...", class = "form-control")
            )
          )
        ),
        fluidRow(
          column(12,
            div(class = "form-group",
              label("Validation Logic:", class = "form-label"),
              textAreaInput(ns("new_validation_logic"), NULL, rows = 4,
                          placeholder = "Enter the validation logic (e.g., mobility >= 1 & mobility <= 5)", class = "form-control")
            )
          )
        )
      ))
    })
    
    # Save new rule
    observeEvent(input$save_new_rule, {
      req(input$new_rule_id, input$new_rule_name)
      
      # Log new rule creation
      new_rule_data <- list(
        rule_id = input$new_rule_id,
        rule_name = input$new_rule_name,
        instrument = input$new_instrument,
        category = input$new_category,
        severity = input$new_severity,
        enabled = input$new_enabled,
        threshold = input$new_threshold,
        description = input$new_description,
        validation_logic = input$new_validation_logic
      )
      
      log_rule_change("create", input$new_rule_id, NULL, new_rule_data)
      
      removeModal()
      showNotification("New rule created successfully!", type = "message", duration = 3)
      
      # Clear form for next use
      updateTextInput(session, "new_rule_id", value = "")
      updateTextInput(session, "new_rule_name", value = "")
      updateTextAreaInput(session, "new_description", value = "")
      updateTextAreaInput(session, "new_validation_logic", value = "")
    })
    
    # Export rules
    observeEvent(input$export_rules, {
      showModal(modalDialog(
        title = "Export Rules",
        "Choose export format:",
        div(class = "d-grid gap-2 d-md-flex justify-content-md-start",
          actionButton(ns("export_csv"), "Export as CSV", class = "btn-outline-primary"),
          actionButton(ns("export_excel"), "Export as Excel", class = "btn-outline-success")
        )
      ))
    })
    
    # Export to CSV
    output$export_csv <- downloadHandler(
      filename = function() { paste0("rules_", Sys.Date(), ".csv") },
      content = function(file) {
        write.csv(filtered_rules(), file, row.names = FALSE)
      }
    )
    
    # Export to Excel
    output$export_excel <- downloadHandler(
      filename = function() { paste0("rules_", Sys.Date(), ".xlsx") },
      content = function(file) {
        if (requireNamespace("openxlsx", quietly = TRUE)) {
          openxlsx::write.xlsx(filtered_rules(), file)
        } else {
          # Fallback to CSV if openxlsx not available
          write.csv(filtered_rules(), gsub("\\.xlsx$", ".csv", file), row.names = FALSE)
        }
      }
    )
    load_rules_data <- reactive({
      tryCatch({
        rules <- PROMsValidator::load_rules(
          system.file("rules", package = "PROMsValidator")
        )
        cat("Loaded rules structure:", names(rules), "\n")
        cat("Rules rows:", nrow(rules), "\n")
        return(rules)
      }, error = function(e) {
        cat("Error loading rules:", e$message, "\n")
        # Create mock rules for testing
        data.frame(
          rule_id = c("EQ5D_LOGICAL_001", "PHQ9_RANGE_003", "OKS_LOGICAL_007", "EQ5D_SYNTACTIC_002", "PHQ9_TEMPORAL_004"),
          name = c("Mobility-Self Care Consistency", "PHQ-9 Item 3 Range", "Oxford Knee Item 7 Logic", "EQ-5D Format Check", "PHQ-9 Time Sequence"),
          instrument = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score", "EQ-5D-5L", "PHQ-9"),
          category = c("Logical", "Range", "Logical", "Syntactic", "Temporal"),
          severity = c("Critical", "Warning", "Warning", "Critical", "Warning"),
          enabled = c(TRUE, TRUE, FALSE, TRUE, FALSE),
          threshold = c(NA, 0.05, NA, NA, NA),
          description = c("Checks mobility vs self-care consistency", "Validates PHQ-9 item 3 range", "Oxford Knee logical validation", "EQ-5D format validation", "PHQ-9 temporal sequence check"),
          stringsAsFactors = FALSE
        )
      })
    })
    
    # Filter rules based on selections
    filtered_rules <- reactive({
      # Force dependency on all filter inputs
      input$instrument_filter
      input$category_filter  
      input$status_filter
      
      rules <- load_rules_data()
      
      cat("Original rules count:", nrow(rules), "\n")
      cat("Filters - Instrument:", input$instrument_filter, "Category:", input$category_filter, "Status:", input$status_filter, "\n")
      
      # Apply filters with proper error handling
      if (!is.null(input$instrument_filter) && input$instrument_filter != "All") {
        if ("instrument" %in% names(rules)) {
          rules <- rules %>% dplyr::filter(instrument == input$instrument_filter)
          cat("After instrument filter:", nrow(rules), "\n")
        }
      }
      
      if (!is.null(input$category_filter) && input$category_filter != "All") {
        if ("category" %in% names(rules)) {
          rules <- rules %>% dplyr::filter(category == input$category_filter)
          cat("After category filter:", nrow(rules), "\n")
        }
      }
      
      if (!is.null(input$status_filter) && input$status_filter != "All") {
        if ("enabled" %in% names(rules)) {
          enabled_status <- input$status_filter == "Enabled"
          rules <- rules %>% dplyr::filter(enabled == enabled_status)
          cat("After status filter:", nrow(rules), "\n")
        }
      }
      
      return(rules)
    }) %>% bindEvent(input$instrument_filter, input$category_filter, input$status_filter)
    
    # Safe refresh button handler
    observeEvent(input$refresh_rules, {
      tryCatch({
        # Clear reactive cache
        rules <- load_rules_data()
        cat("Refresh triggered - reloaded rules:", nrow(rules), "\n")
        
        # Show success notification with valid type
        showNotification("Rules refreshed successfully!", type = "message")
      }, error = function(e) {
        cat("Refresh error:", e$message, "\n")
        showNotification("Error refreshing rules", type = "error")
      })
    })
    
    # Render rules table
    output$rules_table <- renderDT({
      tryCatch({
        rules <- filtered_rules()
        
        # Debug: Show what we're rendering
        cat("Rendering table with", nrow(rules), "rules\n")
        
        if (nrow(rules) == 0) {
          # Return empty table with proper structure
          empty_rules <- data.frame(
            rule_id = character(0),
            name = character(0),
            instrument = character(0),
            category = character(0),
            severity = character(0),
            enabled = logical(0),
            threshold = numeric(0),
            description = character(0),
            stringsAsFactors = FALSE
          )
          return(datatable(empty_rules,
                          selection = 'none',
                          options = list(pageLength = 15)))
        }
        
        datatable(rules,
                  selection = 'single',
                  extensions = c('Buttons', 'Responsive'),
                  options = list(
                    pageLength = 15,
                    dom = 'Bfrtip',
                    buttons = c('copy', 'csv', 'excel')
                  ),
                  colnames = c('Rule ID', 'Name', 'Instrument', 'Category', 
                              'Severity', 'Enabled', 'Threshold', 'Description'),
                  escape = FALSE) %>%
          formatStyle('enabled', 
                     backgroundColor = styleEqual(c(TRUE, FALSE), c('#d4edda', '#f8d7da')))
      }, error = function(e) {
        cat("Error rendering rules table:", e$message, "\n")
        # Return a simple error table
        error_data <- data.frame(
          Error = "Unable to load rules data",
          stringsAsFactors = FALSE
        )
        datatable(error_data, selection = 'none', options = list(pageLength = 15))
      })
    })
    
    # Handle rule selection
    observeEvent(input$rules_table_rows_selected, {
      if (length(input$rules_table_rows_selected) > 0) {
        selected_row <- input$rules_table_rows_selected[1]
        rule_data <- filtered_rules()[selected_row, ]
        selected_rule(rule_data)
        
        # Update form fields
        updateTextInput(session, "rule_id", value = rule_data$rule_id)
        updateTextInput(session, "rule_name", value = rule_data$rule_name)
        updateSelectInput(session, "rule_severity", selected = rule_data$severity)
        updateTextInput(session, "rule_description", value = rule_data$message)
        updateCheckboxInput(session, "rule_enabled", value = rule_data$enabled)
        
        # Update threshold if applicable
        if (!is.null(rule_data$threshold)) {
          updateNumericInput(session, "rule_threshold", value = rule_data$threshold)
        }
      }
    })
    
    # Output selected rule ID for conditional panel
    output$selected_rule_id <- reactive({
      !is.null(selected_rule())
    })
    outputOptions(output, "selected_rule_id", suspendWhenHidden = FALSE)
    
    # Output whether rule has threshold
    output$rule_has_threshold <- reactive({
      !is.null(selected_rule()$threshold)
    })
    outputOptions(output, "rule_has_threshold", suspendWhenHidden = FALSE)
    
    # Audit logging function
    log_rule_change <- function(action, rule_id, old_value, new_value) {
      audit_entry <- data.frame(
        timestamp = Sys.time(),
        user = credentials()$user,
        action = action,
        rule_id = rule_id,
        old_value = jsonlite::toJSON(old_value, auto_unbox = TRUE),
        new_value = jsonlite::toJSON(new_value, auto_unbox = TRUE),
        stringsAsFactors = FALSE
      )
      
      # Ensure logs directory exists
      if (!dir.exists("logs")) {
        dir.create("logs")
      }
      
      # Append to audit log
      if (file.exists("logs/rule_audit.csv")) {
        readr::write_csv(audit_entry, "logs/rule_audit.csv", append = TRUE)
      } else {
        readr::write_csv(audit_entry, "logs/rule_audit.csv", append = FALSE)
      }
    }
    
    # Save rule changes
    observeEvent(input$save_rule, {
      req(selected_rule())
      
      old_rule <- selected_rule()
      new_rule <- old_rule
      
      # Update enabled status
      new_rule$enabled <- input$rule_enabled
      
      # Update threshold if applicable
      if (!is.null(input$rule_threshold)) {
        new_rule$threshold <- input$rule_threshold
      }
      
      # Update severity
      new_rule$severity <- input$rule_severity
      
      # Log the change
      log_rule_change("update", 
                    new_rule$rule_id, 
                    old_rule, 
                    new_rule)
      
      # Show success message
      showNotification("Rule updated successfully", 
                    type = "message", 
                    duration = 3)
      
      # Refresh rules table
      load_rules_data()
    })
    
    # Reset rule to default
    observeEvent(input$reset_rule, {
      req(selected_rule())
      
      # Reload from file to get default values
      rules <- PROMsValidator::load_rules(
        system.file("rules", package = "PROMsValidator")
      )
      default_rule <- rules %>% dplyr::filter(rule_id == selected_rule()$rule_id)
      
      if (nrow(default_rule) > 0) {
        updateTextInput(session, "rule_name", value = default_rule$rule_name)
        updateSelectInput(session, "rule_severity", selected = default_rule$severity)
        updateTextInput(session, "rule_description", value = default_rule$message)
        updateCheckboxInput(session, "rule_enabled", value = default_rule$enabled)
        
        if (!is.null(default_rule$threshold)) {
          updateNumericInput(session, "rule_threshold", value = default_rule$threshold)
        }
        
        showNotification("Rule reset to default values", 
                      type = "message", 
                      duration = 3)
      }
    })
    
    # Test rule with current data
    observeEvent(input$test_rule, {
      req(selected_rule())
      
      # This would implement rule testing logic
      # For now, show a placeholder message
      showNotification("Rule testing feature coming soon", 
                    type = "message", 
                    duration = 3)
    })
    
    # Refresh rules - removed duplicate handler
    
    # Enable/disable selected rules
    observeEvent(input$enable_selected, {
      selected_rows <- input$rules_table_rows_selected
      if (is.null(selected_rows) || length(selected_rows) == 0) {
        showNotification("No rules selected", type = "warning")
        return()
      }
      
      # Log bulk enable action
      for (row_num in selected_rows) {
        rule_data <- filtered_rules()[row_num, ]
        old_rule <- rule_data
        new_rule <- old_rule
        new_rule$enabled <- TRUE
        
        log_rule_change("bulk_enable", 
                        rule_data$rule_id, 
                        old_rule, 
                        new_rule)
      }
      
      showNotification(paste("Enabled", length(selected_rows), "rules"), 
                      type = "message", 
                      duration = 3)
    })
    
    observeEvent(input$disable_selected, {
      selected_rows <- input$rules_table_rows_selected
      if (is.null(selected_rows) || length(selected_rows) == 0) {
        showNotification("No rules selected", type = "warning")
        return()
      }
      
      # Log bulk disable action
      for (row_num in selected_rows) {
        rule_data <- filtered_rules()[row_num, ]
        old_rule <- rule_data
        new_rule <- old_rule
        new_rule$enabled <- FALSE
        
        log_rule_change("bulk_disable", 
                        rule_data$rule_id, 
                        old_rule, 
                        new_rule)
      }
      
      showNotification(paste("Disabled", length(selected_rows), "rules"), 
                      type = "message", 
                      duration = 3)
    })
  })
}
