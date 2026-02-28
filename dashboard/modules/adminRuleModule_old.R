adminRuleModuleUI <- function(id) {
  ns <- NS(id)
  tagList(
    h3("Rule Management"),
    fluidRow(
      column(4, selectInput(ns("instrument_filter"), "Instrument",
                            choices = c("All", "EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
                            selected = "All")),
      column(4, selectInput(ns("category_filter"), "Category",
                            choices = c("All", "syntactic", "range", "logical", "temporal"))),
      column(4, checkboxInput(ns("show_disabled"), "Show disabled rules", value = FALSE))
    ),
    DTOutput(ns("rules_table")),
    br(),
    uiOutput(ns("edit_panel"))
  )
}

adminRuleModuleServer <- function(id, credentials) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    all_rules <- reactive({
      PROMsValidator::load_rules(rule_path = system.file("rules", package = "PROMsValidator")) %>%
        mutate(selected = FALSE)
    })

    filtered_rules <- reactive({
      df <- all_rules()
      if (input$instrument_filter != "All") df <- df %>% filter(instrument == input$instrument_filter)
      if (input$category_filter != "All") df <- df %>% filter(category == input$category_filter)
      if (!input$show_disabled) df <- df %>% filter(enabled == TRUE)
      df
    })

    output$rules_table <- renderDT({
      datatable(
        filtered_rules() %>% select(rule_id, rule_name, instrument, category, severity, enabled),
        selection = "single", options = list(pageLength = 15), rownames = FALSE
      )
    })

    observeEvent(input$rules_table_rows_selected, {
      selected_row <- input$rules_table_rows_selected
      rule_id <- filtered_rules()$rule_id[selected_row]
      rule <- all_rules() %>% filter(rule_id == !!rule_id) %>% as.list()

      output$edit_panel <- renderUI({
        box(width = 12, title = paste("Edit Rule:", rule$rule_id),
            status = "primary", solidHeader = TRUE,
            textInput(ns("edit_rule_id"), "Rule ID", value = rule$rule_id, disabled = TRUE),
            textInput(ns("edit_rule_name"), "Rule Name", value = rule$rule_name),
            selectInput(ns("edit_severity"), "Severity",
                        choices = c("critical", "warning"), selected = rule$severity),
            checkboxInput(ns("edit_enabled"), "Enabled", value = rule$enabled),
            if (!is.null(rule$threshold)) numericInput(ns("edit_threshold"), "Threshold", value = rule$threshold),
            actionButton(ns("save_rule"), "Save Changes", class = "btn-primary"),
            actionButton(ns("cancel_edit"), "Cancel")
        )
      })
      session$userData$current_rule <- rule
    })

    observeEvent(input$save_rule, {
      req(session$userData$current_rule)
      old_rule <- session$userData$current_rule
      updated_rule <- old_rule
      updated_rule$rule_name <- input$edit_rule_name
      updated_rule$severity <- input$edit_severity
      updated_rule$enabled <- input$edit_enabled
      if (!is.null(input$edit_threshold)) updated_rule$threshold <- input$edit_threshold

      showNotification("Rule updated (simulated) – real YAML update not implemented", type = "warning")
      showNotification("Rule updated successfully (simulated)", type = "success")
      output$edit_panel <- renderUI(NULL)
    })

    observeEvent(input$cancel_edit, {
      output$edit_panel <- renderUI(NULL)
    })
  })
}
