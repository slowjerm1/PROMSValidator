library(PROMsValidator)
library(shiny)
library(shinydashboard)
library(DT)
library(plotly)
library(dplyr)
library(readr)
library(readxl)
library(lubridate)
library(shinyjs)
library(scales)
library(tibble)
library(future)

# Set unlimited file upload size (in MB, -1 means unlimited)
options(shiny.maxRequestSize = -1)

# Source modules
source("modules/data_preprocessing.R")
source("modules/visualization_module.R")
source("modules/admin_rule_module.R")
source("modules/performance_monitor.R")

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
      menuItem("Performance Monitor", tabName = "performance", icon = icon("tachometer-alt")),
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
                    fileInput("file", "Choose CSV or Excel File", accept = c(".csv", ".xlsx", ".xls", ".rds"), 
             multiple = FALSE, buttonLabel = "Browse...", placeholder = "No file selected"),
                    div(style = "text-align: center; margin-top: 20px;",
                        actionButton("test_btn", "Test System", class = "btn-info", icon = icon("bug"), style = "margin-right: 10px;"),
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
      tabItem(tabName = "performance",
              performanceMonitorUI("performance")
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
    
    cat("Loading rules from:", rules_path, "\n")
    
    tryCatch({
      rules <- load_rules(rules_path)
      cat("Successfully loaded", nrow(rules), "rules\n")
      rules_reactive(rules)
      showNotification("Rules loaded successfully!")
    }, error = function(e) {
      cat("Error loading rules:", e$message, "\n")
      showNotification("Error loading rules.")
      # Set empty rules to prevent complete failure
      rules_reactive(data.frame())
    })
  })
  
  # Test System Functionality
  observeEvent(input$test_btn, {
    tryCatch({
      showNotification("Running system diagnostics...", type = "message")
      
      # Test 1: Check package loading
      cat("Testing package loading...\n")
      if (!requireNamespace("PROMsValidator", quietly = TRUE)) {
        stop("PROMsValidator package not found")
      }
      
      # Test 2: Check rules loading
      cat("Testing rules loading...\n")
      rules <- rules_reactive()
      if (is.null(rules) || nrow(rules) == 0) {
        showNotification("No rules loaded - attempting to reload...", type = "warning")
        rules_path <- system.file("rules", package = "PROMsValidator")
        if (rules_path == "") rules_path <- "inst/rules"
        rules <- load_rules(rules_path)
        rules_reactive(rules)
      }
      
      # Test 3: Check data availability
      cat("Testing data availability...\n")
      if (is.null(uploaded_data())) {
        showNotification("No data uploaded - creating test data...", type = "warning")
        
        # Create simple test data
        test_data <- data.frame(
          patient_id = paste0("PAT", 1:10),
          record_id = paste0("REC", 1:10),
          mobility = sample(1:5, 10, replace = TRUE),
          self_care = sample(1:5, 10, replace = TRUE),
          usual_activities = sample(1:5, 10, replace = TRUE),
          pain = sample(1:5, 10, replace = TRUE),
          anxiety = sample(1:5, 10, replace = TRUE),
          vas = sample(0:100, 10, replace = TRUE),
          phq1 = sample(0:3, 10, replace = TRUE),
          phq2 = sample(0:3, 10, replace = TRUE),
          phq3 = sample(0:3, 10, replace = TRUE),
          stringsAsFactors = FALSE
        )
        uploaded_data(test_data)
      }
      
      # Test 4: Simple validation test
      cat("Testing simple validation...\n")
      test_results <- PROMsValidator::validate_proms_data(
        data = uploaded_data(),
        instruments = "EQ-5D-5L",
        rule_repository = rules_reactive(),
        return_type = "summary"
      )
      
      showNotification(
        paste0("System test passed! ", 
               nrow(rules_reactive()), " rules loaded, ",
               test_results$total_records, " records validated.")
      )
      
      cat("System test completed successfully\n")
      
    }, error = function(e) {
      showNotification(paste("System test failed:", e$message), duration = 10)
      cat("System test error:", e$message, "\n")
      print(e)
      # Don't re-throw the error to prevent dashboard crash
    })
  })
  
  # File Upload Logic
  observeEvent(input$file, {
    tryCatch({
      req(input$file)
      # preprocess_proms_data takes the file object itself
      df <- preprocess_proms_data(input$file)
      uploaded_data(df)
      showNotification("File uploaded successfully!")
    }, error = function(e) {
      showNotification(paste("Upload error:", e$message))
      cat("Upload error:", e$message, "\n")
      # Don't re-throw to prevent dashboard crash
    })
  })
  
  # Validation Logic
  observeEvent(input$validate_btn, {
    tryCatch({
      req(uploaded_data())
      
      # Show immediate feedback
      showNotification("Starting validation...", type = "message", duration = 2)
      
      withProgress(message = "Validating data...", value = 0, {
        tryCatch({
          # Increment progress to show activity
          incProgress(0.1, detail = "Loading validation rules...")
          
          # Check if rules are available
          rules <- rules_reactive()
          if (is.null(rules) || nrow(rules) == 0) {
            stop("No validation rules available. Please check rule configuration.")
          }
          
          cat("Running validation with", nrow(rules), "rules on", nrow(uploaded_data()), "records\n")
          
          results <- PROMsValidator::validate_proms_data(
            data = uploaded_data(),
            instruments = c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"),
            rule_repository = rules,
            return_type = "full"
          )
          
          incProgress(0.9, detail = "Validation complete!")
          
          # Store results
          validation_results(results)
          
          # Show success notification
          showNotification(
            paste0("Validation completed! Found ", results$summary$total_violations, " violations.")
          )
          
          # Switch to metrics tab
          updateTabItems(session, "tabs", "metrics")
          
        }, error = function(e) {
          # Show detailed error message
          showNotification(
            paste("Validation failed:", e$message), 
            duration = 10
          )
          
          # Log the error for debugging
          cat("Validation Error:", e$message, "\n")
          print(e)
          
          # Create a minimal fallback result so the dashboard doesn't break
          tryCatch({
            fallback_results <- list(
              results = data.frame(
                patient_id = uploaded_data()$patient_id,
                record_id = uploaded_data()$record_id,
                .violation_count = 0,
                .critical_count = 0,
                .warning_count = 0
              ),
              detailed_violations = data.frame(),
              summary = list(
                total_records = nrow(uploaded_data()),
                records_with_violations = 0,
                total_violations = 0,
                critical_violations = 0,
                warning_violations = 0,
                violation_rate = 0,
                rules_applied = 0
              )
            )
            
            validation_results(fallback_results)
            showNotification("Using fallback validation due to errors.")
            
          }, error = function(e2) {
            showNotification("Complete validation failure. Please check system logs.")
            cat("Fallback validation error:", e2$message, "\n")
          })
          
          return(NULL)
        })
      })
    }, error = function(e) {
      showNotification(paste("Validation process failed:", e$message), duration = 10)
      cat("Validation process error:", e$message, "\n")
      # Don't re-throw to prevent dashboard crash
    })
  })
  
  # Render Stats on Upload Tab
  output$upload_stats <- renderUI({
    tryCatch({
      req(uploaded_data())
      df <- uploaded_data()
      tagList(
        valueBox(nrow(df), "Total Records", icon = icon("database"), color = "blue"),
        valueBox(length(unique(df$provider)), "Providers", icon = icon("hospital"), color = "purple"),
        valueBox(length(unique(df$patient_id)), "Patients", icon = icon("users"), color = "green")
      )
    }, error = function(e) {
      cat("Upload stats error:", e$message, "\n")
      return(div("Error loading statistics. Please upload data first."))
    })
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
    tryCatch({
      req(uploaded_data())
      create_completeness_plot(uploaded_data(), c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"))
    }, error = function(e) {
      cat("Completeness plot error:", e$message, "\n")
      plotly_empty() %>% layout(title = "Error loading completeness plot")
    })
  })

  output$viol_dist_plot <- renderPlotly({
    tryCatch({
      req(validation_results())
      create_violation_distribution_plot(validation_results())
    }, error = function(e) {
      cat("Violation distribution plot error:", e$message, "\n")
      plotly_empty() %>% layout(title = "Error loading violation distribution")
    })
  })

  output$pass_rate_plot <- renderPlotly({
    tryCatch({
      req(validation_results())
      create_instrument_pass_rate_plot(validation_results(), c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score"))
    }, error = function(e) {
      cat("Pass rate plot error:", e$message, "\n")
      plotly_empty() %>% layout(title = "Error loading pass rate plot")
    })
  })
  
  output$demographics_ui <- renderUI({
    if (is.null(uploaded_data())) return(empty_state)
    fluidRow(
      box(title = "Age Distribution", plotlyOutput("age_plot")),
      box(title = "Gender", plotlyOutput("gender_plot"))
    )
  })
  
  output$age_plot <- renderPlotly({ 
    tryCatch({
      plot_ly(uploaded_data(), x = ~age, type = "histogram")
    }, error = function(e) {
      cat("Age plot error:", e$message, "\n")
      plotly_empty() %>% layout(title = "Error loading age distribution")
    })
  })
  
  output$gender_plot <- renderPlotly({ 
    tryCatch({
      d <- uploaded_data() %>% group_by(gender) %>% summarise(n=n())
      plot_ly(d, labels = ~gender, values = ~n, type = "pie") 
    }, error = function(e) {
      cat("Gender plot error:", e$message, "\n")
      plotly_empty() %>% layout(title = "Error loading gender distribution")
    })
  })
  
  output$benchmark_ui <- renderUI({
    if (is.null(validation_results())) return(empty_state)
    box(title = "Provider Performance", width = 12, DTOutput("prov_table"))
  })
  
  output$prov_table <- renderDT({
    tryCatch({
      req(validation_results())
      datatable(aggregate_by_provider(uploaded_data(), validation_results()$results))
    }, error = function(e) {
      cat("Provider table error:", e$message, "\n")
      datatable(data.frame(Error = "Error loading provider data"))
    })
  })
  
  output$violations_ui <- renderUI({
    if (is.null(validation_results())) return(empty_state)
    tagList(
      fluidRow(
        box(title = "Violation Filters", width = 12, status = "info", solidHeader = TRUE,
            fluidRow(
              column(3, selectInput("severity_filter", "Severity", 
                                   choices = c("All", "Critical", "Warning"), 
                                   selected = "All")),
              column(3, selectInput("instrument_filter", "Instrument", 
                                   choices = c("All", "EQ-5D-5L", "PHQ-9", "Oxford Knee Score"), 
                                   selected = "All")),
              column(3, selectInput("category_filter", "Category", 
                                   choices = c("All", "syntactic", "range", "logical", "temporal"), 
                                   selected = "All")),
              column(3, textInput("search_filter", "Search", placeholder = "Search rules or messages..."))
            )
        )
      ),
      fluidRow(
        box(title = "Violation Details", width = 12, 
            div(style = "display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px;",
                span(strong("Violations Found:"), span(id = "violation_count", "Loading...")),
                div(
                  downloadButton("download_violations", "Download CSV", class = "btn-success btn-sm"),
                  actionButton("export_excel", "Export Excel", class = "btn-primary btn-sm", style = "margin-left: 5px;")
                )
            ),
            DTOutput("viol_table"))
      )
    )
  })
  
  # Reactive filtered violations
  filtered_violations <- reactive({
    tryCatch({
      req(validation_results())
      violations <- validation_results()$detailed_violations
      
      if (nrow(violations) == 0) return(violations)
      
      # Apply severity filter
      if (input$severity_filter != "All") {
        violations <- violations[violations$severity == tolower(input$severity_filter), ]
      }
      
      # Apply instrument filter (if instrument column exists)
      if ("instrument" %in% names(violations) && input$instrument_filter != "All") {
        violations <- violations[violations$instrument == input$instrument_filter, ]
      }
      
      # Apply category filter (if category column exists)
      if ("category" %in% names(violations) && input$category_filter != "All") {
        violations <- violations[violations$category == input$category_filter, ]
      }
      
      # Apply search filter
      if (input$search_filter != "") {
        search_term <- tolower(input$search_filter)
        violations <- violations[
          grepl(search_term, tolower(violations$rule_id)) |
          grepl(search_term, tolower(violations$rule_name)) |
          grepl(search_term, tolower(violations$message)), 
          drop = FALSE
        ]
      }
      
      return(violations)
    }, error = function(e) {
      cat("Filtered violations error:", e$message, "\n")
      return(data.frame())
    })
  })
  
  # Update violation count
  observe({
    tryCatch({
      req(filtered_violations())
      runjs(paste0("document.getElementById('violation_count').innerText = '", nrow(filtered_violations()), "';"))
    }, error = function(e) {
      cat("Violation count update error:", e$message, "\n")
    })
  })
  
  output$viol_table <- renderDT({
    tryCatch({
      req(filtered_violations())
      
      if (nrow(filtered_violations()) == 0) {
        return(data.frame(Message = "No violations match the current filters."))
      }
      
      datatable(filtered_violations(), 
                options = list(
                  scrollX = TRUE, 
                  pageLength = 25,
                  dom = 'Bfrtip',
                  buttons = c('copy', 'csv', 'excel'),
                  columnDefs = list(
                    list(targets = c(4), render = JS("function(data, type, row) { return data.charAt(0).toUpperCase() + data.slice(1); }"))
                  )
                ),
                extensions = 'Buttons',
                selection = 'single',
                rownames = FALSE) %>%
        formatStyle('severity', 
                     backgroundColor = styleEqual(c('critical', 'warning'), c('#ffebee', '#fff3e0')),
                     color = styleEqual(c('critical', 'warning'), c('#c62828', '#f57c00')))
    }, error = function(e) {
      cat("Violation table error:", e$message, "\n")
      datatable(data.frame(Error = "Error loading violation data"))
    })
  })
  
  # Download filtered violations
  output$download_violations <- downloadHandler(
    filename = function() {
      paste0("violations_", Sys.Date(), "_filtered.csv")
    },
    content = function(file) {
      tryCatch({
        req(filtered_violations())
        write.csv(filtered_violations(), file, row.names = FALSE)
      }, error = function(e) {
        cat("Download error:", e$message, "\n")
        write.csv(data.frame(Error = "No data available for download"), file, row.names = FALSE)
      })
    }
  )
  
  # Export to Excel
  observeEvent(input$export_excel, {
    req(filtered_violations())
    tryCatch({
      # Create temporary file
      temp_file <- tempfile(fileext = ".xlsx")
      writexl::write_xlsx(filtered_violations(), temp_file)
      
      # Show notification and trigger download
      showNotification("Excel file prepared for download!", duration = 3)
      
      # Use JavaScript to trigger download
      runjs(paste0("
        var link = document.createElement('a');
        link.href = '", temp_file, "';
        link.download = 'violations_", Sys.Date(), "_filtered.xlsx';
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
      "))
    }, error = function(e) {
      showNotification(paste("Excel export error:", e$message))
    })
  })
  
  # Rule Management
  credentials <- reactive(list(is_admin = TRUE, user = "admin"))
  adminRuleModuleServer("admin_rules", credentials, rules_reactive)
  
  # Performance Monitor
  performanceMonitorServer("performance", uploaded_data, validation_results)
}

shinyApp(ui, server)
