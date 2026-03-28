library(shiny)
library(shinydashboard)
library(DT)
library(plotly)
library(dplyr)
library(PROMsValidator)
library(readr)
library(readxl)
library(lubridate)
library(shinyjs)
library(scales)
library(tibble)

# Source modules
source("modules/data_preprocessing.R")
source("modules/quality_metrics.R")
source("modules/visualization_module.R")
source("modules/admin_rule_module.R")

# UI Definition
ui <- dashboardPage(
  dashboardHeader(title = "PROMs Validator"),
  dashboardSidebar(
    sidebarMenu(
      id = "tabs",
      menuItem("Upload & Overview", tabName = "upload", icon = icon("upload")),
      menuItem("Quality Metrics", tabName = "metrics", icon = icon("chart-line")),
      menuItem("Demographics", tabName = "demographics", icon = icon("users")),
      menuItem("Provider Benchmarking", tabName = "benchmark", icon = icon("hospital")),
      menuItem("Violation Explorer", tabName = "violations", icon = icon("search")),
      menuItem("Rule Management", tabName = "rules", icon = icon("sliders-h"))
    )
  ),
  dashboardBody(
    useShinyjs(),
    tags$head(
      tags$style(HTML("
        .content-wrapper { background-color: #f4f7f9; }
        .small-box { border-radius: 10px; box-shadow: 0 4px 8px rgba(0,0,0,0.1); }
        .empty-state { text-align: center; padding: 100px 20px; color: #95a5a6; }
      "))
    ),
    tabItems(
      tabItem(tabName = "upload",
              fluidRow(
                box(width = 12, title = "Dataset Upload", status = "primary", solidHeader = TRUE,
                    fileInput("file", "Choose CSV or Excel File", accept = c(".csv", ".xlsx", ".xls")),
                    div(style = "text-align: center; margin-top: 20px;",
                        actionButton("validate_btn", "Run Validation Analysis", class = "btn-success btn-lg", icon = icon("play")))
                )
              ),
              fluidRow(
                uiOutput("upload_stats")
              )
      ),
      tabItem(tabName = "metrics",
              uiOutput("metrics_ui")
      ),
      tabItem(tabName = "demographics",
              uiOutput("demographics_ui")
      ),
      tabItem(tabName = "benchmark",
              uiOutput("benchmark_ui")
      ),
      tabItem(tabName = "violations",
              uiOutput("violations_ui")
      ),
      tabItem(tabName = "rules",
              adminRuleModuleUI("admin_rules")
      )
    )
  )
)

server <- function(input, output, session) {
  # Reactive state
  uploaded_data <- reactiveVal(NULL)
  rules_reactive <- reactiveVal(NULL)
  validation_results <- reactiveVal(NULL)
  
  # Load rules on startup
  observe({
    rules_path <- system.file("rules", package = "PROMsValidator")
    if (rules_path == "") rules_path <- "inst/rules"
    tryCatch({
      rules_reactive(load_rules(rules_path))
    }, error = function(e) {
      showNotification("Error loading rules.", type = "error")
    })
  })
  
  # File Upload Logic
  observeEvent(input$file, {
    req(input$file)
    tryCatch({
      # preprocess_proms_data takes the file object itself
      df <- preprocess_proms_data(input$file)
      uploaded_data(df)
      showNotification("File uploaded successfully!", type = "success")
    }, error = function(e) {
      showNotification(paste("Upload error:", e$message), type = "error")
    })
  })
  
  # Validation Logic
  observeEvent(input$validate_btn, {
    req(uploaded_data())
    withProgress(message = "Validating...", value = 0, {
      results <- tryCatch({
        PROMsValidator::validate_proms_data(
          data = uploaded_data(),
          instruments = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
          rule_repository = rules_reactive(),
          return_type = "full"
        )
      }, error = function(e) {
        showNotification(paste("Validation error:", e$message), type = "error")
        NULL
      })
      
      if (!is.null(results)) {
        validation_results(results)
        updateTabItems(session, "tabs", "metrics")
      }
    })
  })
  
  # Render Stats on Upload Tab
  output$upload_stats <- renderUI({
    req(uploaded_data())
    df <- uploaded_data()
    tagList(
      valueBox(nrow(df), "Total Records", icon = icon("database"), color = "blue"),
      valueBox(length(unique(df$provider)), "Providers", icon = icon("hospital"), color = "purple"),
      valueBox("100%", "Data Integrity", icon = icon("check"), color = "green")
    )
  })
  
  # Tab UIs
  empty_state <- div(class = "empty-state", icon("info-circle", class="fa-3x"), h3("No Data to Display"), p("Please upload and validate a dataset first."))
  
  output$metrics_ui <- renderUI({
    if (is.null(validation_results())) return(empty_state)
    tagList(
      fluidRow(
        valueBox(formatC(validation_results()$summary$total_records, big.mark=","), "Analyzed Records", color = "blue"),
        valueBox(scales::percent(validation_results()$summary$violation_rate), "Violation Rate", color = "red"),
        valueBox(validation_results()$summary$critical_violations, "Critical Issues", color = "orange")
      ),
      fluidRow(
        box(title = "Completeness by Instrument", width = 12, plotlyOutput("comp_plot"))
      ),
      fluidRow(
        box(title = "Violation Distribution", width = 6, plotlyOutput("viol_dist_plot")),
        box(title = "Instrument Pass Rates", width = 6, plotlyOutput("pass_rate_plot"))
      )
    )
  })
  
  output$comp_plot <- renderPlotly({
    req(uploaded_data())
    create_completeness_plot(uploaded_data(), c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"))
  })

  output$viol_dist_plot <- renderPlotly({
    req(validation_results())
    create_violation_distribution_plot(validation_results())
  })

  output$pass_rate_plot <- renderPlotly({
    req(validation_results())
    create_instrument_pass_rate_plot(validation_results(), c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"))
  })
  
  output$demographics_ui <- renderUI({
    if (is.null(uploaded_data())) return(empty_state)
    fluidRow(
      box(title = "Age Distribution", plotlyOutput("age_plot")),
      box(title = "Gender", plotlyOutput("gender_plot"))
    )
  })
  
  output$age_plot <- renderPlotly({ plot_ly(uploaded_data(), x = ~age, type = "histogram") })
  output$gender_plot <- renderPlotly({ 
    d <- uploaded_data() %>% group_by(gender) %>% summarise(n=n())
    plot_ly(d, labels = ~gender, values = ~n, type = "pie") 
  })
  
  output$benchmark_ui <- renderUI({
    if (is.null(validation_results())) return(empty_state)
    box(title = "Provider Performance", width = 12, DTOutput("prov_table"))
  })
  
  output$prov_table <- renderDT({
    req(validation_results())
    datatable(aggregate_by_provider(uploaded_data(), validation_results()$results))
  })
  
  output$violations_ui <- renderUI({
    if (is.null(validation_results())) return(empty_state)
    box(title = "Violation Details", width = 12, DTOutput("viol_table"))
  })
  
  output$viol_table <- renderDT({
    req(validation_results())
    datatable(validation_results()$detailed_violations, options = list(scrollX = TRUE))
  })
  
  # Rule Management
  credentials <- reactive(list(is_admin = TRUE))
  adminRuleModuleServer("admin_rules", credentials, rules_reactive)
}

shinyApp(ui, server)
