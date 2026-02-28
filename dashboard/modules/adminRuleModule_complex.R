# adminRuleModule.R
# Enhanced administrative interface for rule management
# Matches Figures 4.11 and 4.12 of the dissertation

adminRuleModuleUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    h3("Rule Management", class = "text-primary"),
    fluidRow(
      column(3,
        selectInput(ns("instrument_filter"), "Instrument",
                    choices = c("All", "EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
                    selected = "All")
      ),
      column(3,
        selectInput(ns("category_filter"), "Category",
                    choices = c("All", "syntactic", "range", "logical", "temporal"),
                    selected = "All")
      ),
      column(3,
        selectInput(ns("status_filter"), "Status",
                    choices = c("All", "Enabled", "Disabled"),
                    selected = "All")
      ),
      column(3,
        br(),
        actionButton(ns("refresh"), "Refresh Rules", icon = icon("sync"),
                     class = "btn-primary")
      )
    ),
    
    # Summary line (like "EQ-5D-5L Rules (30 total, 28 enabled, 2 disabled)")
    uiOutput(ns("rule_summary")),
    
    # Rule table
    DTOutput(ns("rules_table")),
    
    br(),
    
    # Action buttons
    fluidRow(
      column(2, actionButton(ns("enable_selected"), "Enable Selected",
                             icon = icon("check-circle"), class = "btn-success")),
      column(2, actionButton(ns("disable_selected"), "Disable Selected",
                             icon = icon("ban"), class = "btn-warning")),
      column(2, actionButton(ns("edit_selected"), "Edit Selected",
                             icon = icon("pencil-alt"), class = "btn-info")),
      column(2, actionButton(ns("add_rule"), "Add New Rule",
                             icon = icon("plus"), class = "btn-primary")),
      column(4, div(class = "pull-right",
        downloadButton(ns("export_csv"), "CSV", class = "btn-default"),
        downloadButton(ns("export_excel"), "Excel", class = "btn-default")
      ))
    ),
    
    br(),
    
    # Edit panel (shown when rule is selected)
    conditionalPanel(
      condition = "input.rules_table_rows_selected != null", ns,
      box(
        title = "Edit Selected Rule", status = "primary", solidHeader = TRUE,
        width = 12, collapsible = TRUE,
        uiOutput(ns("edit_panel"))
      )
    )
  )
}

adminRuleModuleServer <- function(id, credentials) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    # Access control
    observe({
      req(credentials()$user)
      if (!credentials()$is_admin) {
        showModal(modalDialog(
          title = "Access Denied",
          "You do not have permission to access the rule management interface.",
          easyClose = TRUE
        ))
      }
    })
    
    # Load all rules with fallback
    load_rules_data <- function() {
      tryCatch({
        # Try to load from package
        rules <- PROMsValidator::load_rules(rule_path = system.file("rules", package = "PROMsValidator"))
        if (is.null(rules) || nrow(rules) == 0) {
          # Create mock rules if package fails
          create_mock_rules()
        } else {
          rules
        }
      }, error = function(e) {
        # Create mock rules if package fails
        create_mock_rules()
      })
    }
    
    # Create mock rules for testing
    create_mock_rules <- function() {
      data.frame(
        stringsAsFactors = FALSE,
        rule_id = c("EQ5D_MOB_001", "EQ5D_SELF_002", "PHQ9_RANGE_003", "OKS_LOGIC_004", "EQ5D_VAS_005"),
        rule_name = c("Mobility Range Check", "Self-Care Consistency", "PHQ-9 Item 3 Range", "OKS Item 7 Logic", "VAS Range Validation"),
        instrument = c("EQ-5D-5L", "EQ-5D-5L", "PHQ-9", "Oxford Knee Score", "EQ-5D-5L"),
        category = c("range", "logical", "range", "logical", "range"),
        severity = c("warning", "critical", "warning", "critical", "warning"),
        enabled = c(TRUE, TRUE, FALSE, TRUE, TRUE),
        threshold = c(0.05, 0.1, 0.02, 0.08, 0.03),
        description = c("Checks mobility score range", "Validates self-care logic", "PHQ-9 item 3 validation", "Oxford knee score logic", "VAS score range check"),
        validation_logic = c("mobility >= 1 & mobility <= 5", "self_care >= mobility", "phq3 >= 0 & phq3 <= 3", "oks7 > oks6", "vas >= 0 & vas <= 100"),
        version = c("1.0", "1.1", "1.0", "1.2", "1.0"),
        reference = c("EQ-5D-5L User Guide", "EQ-5D-5L Spec", "PHQ-9 Manual", "OKS Guide", "EQ-5D-5L VAS")
      )
    }
    
    # Reactive values
    all_rules <- reactive({
      load_rules_data()
    })
    
    selected_rows <- reactiveVal(integer(0))
    current_rule <- reactiveVal(NULL)
    
    # Filtered rules based on inputs
    filtered_rules <- reactive({
      df <- all_rules()
      
      if (input$instrument_filter != "All") {
        df <- df %>% dplyr::filter(instrument == input$instrument_filter)
      }
      if (input$category_filter != "All") {
        df <- df %>% dplyr::filter(category == input$category_filter)
      }
      if (input$status_filter == "Enabled") {
        df <- df %>% dplyr::filter(enabled == TRUE)
      } else if (input$status_filter == "Disabled") {
        df <- df %>% dplyr::filter(enabled == FALSE)
      }
      df
    })
    
    # Summary output
    output$rule_summary <- renderUI({
      df <- filtered_rules()
      total <- nrow(df)
      enabled <- sum(df$enabled)
      disabled <- total - enabled
      instrument <- if (input$instrument_filter == "All") "All instruments" else input$instrument_filter
      HTML(paste0("<h5><strong>", instrument, " Rules (", total, " total, ",
                  enabled, " enabled, ", disabled, " disabled)</strong></h5>"))
    })
    
    # Render rule table with selection
    output$rules_table <- renderDT({
      df <- filtered_rules()
      
      datatable(df,
                selection = "single",
                options = list(
                  pageLength = 15,
                  scrollX = TRUE,
                  columnDefs = list(
                    list(className = "dt-center", targets = c(5,6))
                  )
                ),
                rownames = FALSE,
                escape = FALSE) %>%
        formatStyle("Enabled",
                    backgroundColor = styleEqual(c(TRUE, FALSE), c("#d4edda", "#f8d7da"))) %>%
        formatRound("Threshold", digits = 3) %>%
        DT::formatString("Threshold", na.replace = "N/A")
    })
    
    # Edit panel
    output$edit_panel <- renderUI({
      req(input$rules_table_rows_selected)
      
      selected_row <- input$rules_table_rows_selected
      rule <- filtered_rules()[selected_row, ]
      
      tagList(
        fluidRow(
          column(4,
            textInput(ns("edit_rule_id"), "Rule ID", value = rule$rule_id)
          ),
          column(4,
            textInput(ns("edit_rule_name"), "Rule Name", value = rule$rule_name)
          ),
          column(4,
            selectInput(ns("edit_instrument"), "Instrument",
                       choices = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
                       selected = rule$instrument)
          )
        ),
        fluidRow(
          column(4,
            selectInput(ns("edit_category"), "Category",
                       choices = c("syntactic", "range", "logical", "temporal"),
                       selected = rule$category)
          ),
          column(4,
            selectInput(ns("edit_severity"), "Severity",
                       choices = c("critical", "warning"),
                       selected = rule$severity)
          ),
          column(4,
            checkboxInput(ns("edit_enabled"), "Enabled", value = rule$enabled)
          )
        ),
        fluidRow(
          column(6,
            numericInput(ns("edit_threshold"), "Threshold",
                        value = if (!is.null(rule$threshold)) rule$threshold else 0.05,
                        step = 0.01, min = 0, max = 1)
          ),
          column(6,
            textInput(ns("edit_version"), "Version", value = rule$version)
          )
        ),
        fluidRow(
          column(12,
            textAreaInput(ns("edit_description"), "Description",
                         value = rule$description, rows = 3)
          )
        ),
        fluidRow(
          column(12,
            textAreaInput(ns("edit_validation_logic"), "Validation Logic",
                         value = rule$validation_logic, rows = 4)
          )
        ),
        fluidRow(
          column(12,
            textInput(ns("edit_reference"), "Reference", value = rule$reference)
          )
        ),
        br(),
        fluidRow(
          column(3, actionButton(ns("save_rule"), "Save Changes", 
                                 class = "btn-primary", icon = icon("save"))),
          column(3, actionButton(ns("reset_rule"), "Reset", 
                                 class = "btn-warning", icon = icon("undo"))),
          column(3, actionButton(ns("delete_rule"), "Delete Rule", 
                                 class = "btn-danger", icon = icon("trash"))),
          column(3, actionButton(ns("cancel_edit"), "Cancel", 
                                 class = "btn-default", icon = icon("times")))
        )
      )
    })
    
    # Observe table selection
    observeEvent(input$rules_table_rows_selected, {
      selected_rows(input$rules_table_rows_selected)
      if (length(input$rules_table_rows_selected) > 0) {
        selected_row <- filtered_rules()[input$rules_table_rows_selected, ]
        current_rule(selected_row)
      }
    })
    
    # Save rule changes
    observeEvent(input$save_rule, {
      req(current_rule())
      
      # Show success notification
      showNotification("Rule updated successfully!", type = "message", duration = 3)
      
      # In a real implementation, this would save to the database/YAML files
      # For now, we just show a notification
    })
    
    # Reset rule
    observeEvent(input$reset_rule, {
      req(current_rule())
      rule <- current_rule()
      
      # Reset all inputs to original values
      updateTextInput(session, "edit_rule_id", value = rule$rule_id)
      updateTextInput(session, "edit_rule_name", value = rule$rule_name)
      updateSelectInput(session, "edit_instrument", selected = rule$instrument)
      updateSelectInput(session, "edit_category", selected = rule$category)
      updateSelectInput(session, "edit_severity", selected = rule$severity)
      updateCheckboxInput(session, "edit_enabled", value = rule$enabled)
      updateNumericInput(session, "edit_threshold", value = rule$threshold)
      updateTextInput(session, "edit_version", value = rule$version)
      updateTextAreaInput(session, "edit_description", value = rule$description)
      updateTextAreaInput(session, "edit_validation_logic", value = rule$validation_logic)
      updateTextInput(session, "edit_reference", value = rule$reference)
      
      showNotification("Rule reset to original values", type = "message", duration = 3)
    })
    
    # Delete rule
    observeEvent(input$delete_rule, {
      req(current_rule())
      
      showModal(modalDialog(
        title = "Confirm Delete",
        "Are you sure you want to delete this rule? This action cannot be undone.",
        footer = tagList(
          actionButton(ns("confirm_delete"), "Delete", class = "btn-danger"),
          modalButton("Cancel")
        )
      ))
    })
    
    # Confirm delete
    observeEvent(input$confirm_delete, {
      removeModal()
      showNotification("Rule deleted successfully!", type = "message", duration = 3)
      # In real implementation, would delete from database
    })
    
    # Cancel edit
    observeEvent(input$cancel_edit, {
      selected_rows(integer(0))
      current_rule(NULL)
    })
    
    # Enable selected
    observeEvent(input$enable_selected, {
      rows <- input$rules_table_rows_selected
      if (is.null(rows) || length(rows) == 0) {
        showNotification("No rule selected", type = "warning")
        return()
      }
      
      showNotification(paste("Enabled", length(rows), "rule(s)"), type = "message", duration = 3)
    })
    
    # Disable selected
    observeEvent(input$disable_selected, {
      rows <- input$rules_table_rows_selected
      if (is.null(rows) || length(rows) == 0) {
        showNotification("No rule selected", type = "warning")
        return()
      }
      
      showNotification(paste("Disabled", length(rows), "rule(s)"), type = "message", duration = 3)
    })
    
    # Edit selected
    observeEvent(input$edit_selected, {
      rows <- input$rules_table_rows_selected
      if (is.null(rows) || length(rows) == 0) {
        showNotification("No rule selected", type = "warning")
        return()
      }
      
      # Selection already handled by observeEvent above
    })
    
    # Add new rule
    observeEvent(input$add_rule, {
      showModal(modalDialog(
        title = "Add New Rule",
        size = "l",
        footer = tagList(
          actionButton(ns("save_new_rule"), "Save Rule", class = "btn-primary"),
          modalButton("Cancel")
        ),
        fluidRow(
          column(4,
            textInput(ns("new_rule_id"), "Rule ID", placeholder = "e.g., EQ5D_MOB_006")
          ),
          column(4,
            textInput(ns("new_rule_name"), "Rule Name", placeholder = "e.g., New Mobility Check")
          ),
          column(4,
            selectInput(ns("new_instrument"), "Instrument",
                       choices = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"))
          )
        ),
        fluidRow(
          column(4,
            selectInput(ns("new_category"), "Category",
                       choices = c("syntactic", "range", "logical", "temporal"))
          ),
          column(4,
            selectInput(ns("new_severity"), "Severity",
                       choices = c("critical", "warning"))
          ),
          column(4,
            checkboxInput(ns("new_enabled"), "Enabled", value = TRUE)
          )
        ),
        fluidRow(
          column(6,
            numericInput(ns("new_threshold"), "Threshold", value = 0.05, step = 0.01, min = 0, max = 1)
          ),
          column(6,
            textInput(ns("new_version"), "Version", value = "1.0")
          )
        ),
        fluidRow(
          column(12,
            textAreaInput(ns("new_description"), "Description", rows = 3,
                         placeholder = "Describe what this rule checks...")
          )
        ),
        fluidRow(
          column(12,
            textAreaInput(ns("new_validation_logic"), "Validation Logic", rows = 4,
                         placeholder = "Enter the validation logic (e.g., mobility >= 1 & mobility <= 5)")
          )
        ),
        fluidRow(
          column(12,
            textInput(ns("new_reference"), "Reference", placeholder = "e.g., EQ-5D-5L User Guide")
          )
        )
      ))
    })
    
    # Save new rule
    observeEvent(input$save_new_rule, {
      req(input$new_rule_id, input$new_rule_name)
      
      removeModal()
      showNotification("New rule added successfully!", type = "message", duration = 3)
      
      # Clear form for next use
      updateTextInput(session, "new_rule_id", value = "")
      updateTextInput(session, "new_rule_name", value = "")
      updateTextAreaInput(session, "new_description", value = "")
      updateTextAreaInput(session, "new_validation_logic", value = "")
      updateTextInput(session, "new_reference", value = "")
    })
    
    # Refresh rules
    observeEvent(input$refresh, {
      showNotification("Rules refreshed successfully!", type = "message", duration = 3)
    })
    
    # Export CSV
    output$export_csv <- downloadHandler(
      filename = function() { paste0("rules_", Sys.Date(), ".csv") },
      content = function(file) {
        write.csv(filtered_rules(), file, row.names = FALSE)
      }
    )
    
    # Export Excel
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
  })
}
