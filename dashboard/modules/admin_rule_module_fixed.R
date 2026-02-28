# Administrative Rule Management Interface (Section 4.4)

#' @import shiny
#' @import DT
#' @import dplyr
#' @import jsonlite

#' Admin Rule Module UI
#'
#' Creates UI for rule management interface
#' @param id Module id
#' @return UI elements
adminRuleModuleUI <- function(id) {
  ns <- NS(id)
  
  fluidRow(
    box(
      title = "Rule Management", status = "primary", solidHeader = TRUE,
      width = 12, collapsible = TRUE,
      
      # Filters and controls
      fluidRow(
        column(3,
          selectInput(ns("instrument_filter"), "Instrument:",
                    choices = c("All", "EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
                    selected = "All")
        ),
        column(3,
          selectInput(ns("category_filter"), "Category:",
                    choices = c("All", "Syntactic", "Range", "Logical", "Temporal"),
                    selected = "All")
        ),
        column(3,
          selectInput(ns("status_filter"), "Status:",
                    choices = c("All", "Enabled", "Disabled"),
                    selected = "All")
        ),
        column(3,
          div(style = "margin-top: 25px;",
            actionButton(ns("refresh_rules"), "Refresh Rules", 
                       class = "btn-info", icon = icon("refresh"))
          )
        )
      ),
      
      hr(),
      
      # Rules table
      DTOutput(ns("rules_table")),
      
      hr(),
      
      # Rule editing panel
      conditionalPanel(
        condition = "output.selected_rule_id",
        wellPanel(
          h4("Edit Rule"),
          fluidRow(
            column(6,
              textInput(ns("rule_id"), "Rule ID:")
            ),
            column(6,
              selectInput(ns("rule_severity"), "Severity:",
                        choices = c("Critical", "Warning"))
            )
          ),
          fluidRow(
            column(12,
              textInput(ns("rule_name"), "Rule Name:")
            )
          ),
          fluidRow(
            column(12,
              textAreaInput(ns("rule_description"), "Description:", 
                          rows = 3)
            )
          ),
          fluidRow(
            column(6,
              conditionalPanel(
                condition = "output.rule_has_threshold",
                numericInput(ns("rule_threshold"), "Threshold:", 
                           value = 0.05, step = 0.01, min = 0, max = 1)
              )
            ),
            column(6,
              div(style = "margin-top: 25px;",
                checkboxInput(ns("rule_enabled"), "Enable Rule", value = TRUE)
              )
            )
          ),
          fluidRow(
            column(12,
              div(style = "margin-top: 15px;",
                actionButton(ns("save_rule"), "Save Changes", 
                           class = "btn-success", icon = icon("save")),
                actionButton(ns("reset_rule"), "Reset to Default", 
                           class = "btn-warning", icon = icon("undo")),
                actionButton(ns("test_rule"), "Test with Current Data", 
                           class = "btn-info", icon = icon("play"))
              )
            )
          )
        )
      )
    )
  )
}

#' Admin Rule Module Server
#'
#' Server logic for rule management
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
    
    # Reactive values for selected rule
    selected_rule <- reactiveVal(NULL)
    
    # Load rules from repository
    load_rules_data <- reactive({
      PROMsValidator::load_rules(
        system.file("rules", package = "PROMsValidator")
      )
    })
    
    # Filter rules based on selections
    filtered_rules <- reactive({
      rules <- load_rules_data()
      
      # Apply filters
      if (input$instrument_filter != "All") {
        rules <- rules %>% dplyr::filter(instrument == input$instrument_filter)
      }
      
      if (input$category_filter != "All") {
        rules <- rules %>% dplyr::filter(category == input$category_filter)
      }
      
      if (input$status_filter != "All") {
        enabled_status <- input$status_filter == "Enabled"
        rules <- rules %>% dplyr::filter(enabled == enabled_status)
      }
      
      return(rules)
    })
    
    # Render rules table
    output$rules_table <- renderDT({
      rules <- filtered_rules()
      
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
                    type = "success", 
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
                      type = "info", 
                      duration = 3)
      }
    })
    
    # Test rule with current data
    observeEvent(input$test_rule, {
      req(selected_rule())
      
      # This would implement rule testing logic
      # For now, show a placeholder message
      showNotification("Rule testing feature coming soon", 
                    type = "info", 
                    duration = 3)
    })
    
    # Refresh rules
    observeEvent(input$refresh_rules, {
      load_rules_data()
      showNotification("Rules refreshed", type = "success", duration = 2)
    })
    
    # Enable/disable selected rules
    observeEvent(input$enable_selected, {
      # Implementation for bulk enable
      showNotification("Bulk enable feature coming soon", type = "info")
    })
    
    observeEvent(input$disable_selected, {
      # Implementation for bulk disable
      showNotification("Bulk disable feature coming soon", type = "info")
    })
  })
}
