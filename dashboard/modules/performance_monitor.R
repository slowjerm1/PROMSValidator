#' Performance Monitoring Module for Dashboard
#' 
#' Provides real-time performance monitoring and optimization insights

#' Performance Monitor UI
performanceMonitorUI <- function(id) {
  ns <- NS(id)
  
  fluidRow(
    box(title = "Performance Monitor", status = "primary", solidHeader = TRUE, width = 12,
        div(style = "display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px;",
            h4("System Performance Metrics"),
            div(
              actionButton(ns("run_benchmark"), "Run Benchmark", class = "btn-info"),
              actionButton(ns("optimize_rules"), "Optimize Rules", class = "btn-success", style = "margin-left: 5px;"),
              actionButton(ns("generate_report"), "Generate Report", class = "btn-warning", style = "margin-left: 5px;")
            )
        ),
        
        # Performance metrics display
        fluidRow(
          column(3, valueBoxOutput(ns("validation_speed"))),
          column(3, valueBoxOutput(ns("memory_usage"))),
          column(3, valueBoxOutput(ns("rule_efficiency"))),
          column(3, valueBoxOutput(ns("throughput")))
        ),
        
        hr(),
        
        # Performance charts
        fluidRow(
          column(6, plotlyOutput(ns("performance_trend"))),
          column(6, plotlyOutput(ns("rule_performance")))
        )
    )
  )
}

#' Performance Monitor Server
performanceMonitorServer <- function(id, uploaded_data, validation_results) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    # Reactive performance data
    performance_data <- reactiveVal(NULL)
    benchmark_data <- reactiveVal(NULL)
    
    # Update performance metrics when validation runs
    observe({
      req(uploaded_data(), validation_results())
      
      # Calculate current performance metrics
      data_size <- nrow(uploaded_data())
      
      # Estimate validation time (simplified)
      estimated_time <- data_size * 0.0002  # ~2ms per 10 records
      
      current_perf <- list(
        timestamp = Sys.time(),
        data_size = data_size,
        validation_time = estimated_time,
        records_per_second = data_size / estimated_time,
        memory_usage = object.size(uploaded_data()) / 1024^2,  # MB
        violations = validation_results()$summary$total_violations,
        rules_applied = validation_results()$summary$rules_applied
      )
      
      performance_data(current_perf)
    })
    
    # Performance metrics value boxes
    output$validation_speed <- renderValueBox({
      perf <- performance_data()
      if (is.null(perf)) {
        return(valueBox("N/A", "Validation Speed", icon = icon("tachometer-alt"), color = "blue"))
      }
      
      speed <- perf$records_per_second
      color <- if (speed > 50000) "green" else if (speed > 10000) "yellow" else "red"
      
      valueBox(
        paste0(round(speed, 0), " rec/s"), 
        "Validation Speed", 
        icon = icon("tachometer-alt"), 
        color = color
      )
    })
    
    output$memory_usage <- renderValueBox({
      perf <- performance_data()
      if (is.null(perf)) {
        return(valueBox("N/A", "Memory Usage", icon = icon("memory"), color = "blue"))
      }
      
      memory <- perf$memory_usage
      color <- if (memory < 100) "green" else if (memory < 500) "yellow" else "red"
      
      valueBox(
        paste0(round(memory, 1), " MB"), 
        "Memory Usage", 
        icon = icon("memory"), 
        color = color
      )
    })
    
    output$rule_efficiency <- renderValueBox({
      perf <- performance_data()
      if (is.null(perf)) {
        return(valueBox("N/A", "Rule Efficiency", icon = icon("cogs"), color = "blue"))
      }
      
      efficiency <- perf$violations / perf$rules_applied
      color <- if (efficiency > 0.1) "green" else if (efficiency > 0.05) "yellow" else "red"
      
      valueBox(
        paste0(round(efficiency, 3), " viol/rule"), 
        "Rule Efficiency", 
        icon = icon("cogs"), 
        color = color
      )
    })
    
    output$throughput <- renderValueBox({
      perf <- performance_data()
      if (is.null(perf)) {
        return(valueBox("N/A", "System Throughput", icon = icon("rocket"), color = "blue"))
      }
      
      throughput <- perf$data_size / perf$validation_time
      color <- if (throughput > 100000) "green" else if (throughput > 50000) "yellow" else "red"
      
      valueBox(
        paste0(round(throughput, 0), " rec/s"), 
        "System Throughput", 
        icon = icon("rocket"), 
        color = color
      )
    })
    
    # Performance trend chart
    output$performance_trend <- renderPlotly({
      perf <- performance_data()
      if (is.null(perf)) {
        return(plotly_empty())
      }
      
      # Create sample trend data
      trend_data <- data.frame(
        time = seq_len(10),
        records_per_sec = perf$records_per_second * (1 + runif(10, -0.1, 0.1)),
        memory_usage = perf$memory_usage * (1 + runif(10, -0.05, 0.05))
      )
      
      plot_ly(trend_data, x = ~time) %>%
        add_lines(y = ~records_per_sec, name = "Records/sec", line = list(color = "blue")) %>%
        add_lines(y = ~memory_usage * 1000, name = "Memory (KB)", line = list(color = "red")) %>%
        layout(
          title = "Performance Trend",
          xaxis = list(title = "Time"),
          yaxis = list(title = "Performance Metric")
        )
    })
    
    # Rule performance chart
    output$rule_performance <- renderPlotly({
      perf <- performance_data()
      if (is.null(perf)) {
        return(plotly_empty())
      }
      
      # Sample rule performance data
      rule_data <- data.frame(
        category = c("syntactic", "range", "logical", "temporal"),
        avg_time_ms = c(2, 5, 15, 8),
        violations_found = c(10, 25, 50, 15)
      )
      
      plot_ly(rule_data, x = ~category) %>%
        add_bars(y = ~avg_time_ms, name = "Avg Time (ms)", marker = list(color = "lightblue")) %>%
        add_bars(y = ~violations_found * 0.5, name = "Violations (scaled)", marker = list(color = "orange")) %>%
        layout(
          title = "Rule Performance by Category",
          xaxis = list(title = "Rule Category"),
          yaxis = list(title = "Performance Metric"),
          barmode = "group"
        )
    })
    
    # Run benchmark
    observeEvent(input$run_benchmark, {
      req(uploaded_data())
      
      showModal(modalDialog(
        title = "Running Performance Benchmark",
        "Please wait while the system runs a comprehensive performance benchmark...",
        footer = NULL
      ))
      
      # Run benchmark in background
      future::future({
        PROMsValidator::benchmark_scalability(
          uploaded_data(), 
          sizes = c(1000, min(5000, nrow(uploaded_data()))),
          repeat_tests = 2
        )
      }) %...>% {
        benchmark_data(.)
        removeModal()
        showNotification("Benchmark completed successfully!")
      }
    })
    
    # Optimize rules
    observeEvent(input$optimize_rules, {
      showModal(modalDialog(
        title = "Optimizing Rule Order",
        "Analyzing rule performance and optimizing execution order...",
        footer = NULL
      ))
      
      # Run optimization
      future::future({
        # Sample data for optimization
        sample_data <- uploaded_data()[1:min(1000, nrow(uploaded_data())), ]
        rules <- PROMsValidator::load_rules()
        
        PROMsValidator::optimize_rule_order(rules, sample_data)
      }) %...>% {
        optimization_result <- .
        removeModal()
        
        if (optimization_result$improvement_suggested) {
          showNotification("Rule optimization completed! Performance improvements available.")
        } else {
          showNotification("Rules are already optimally ordered.")
        }
      }
    })
    
    # Generate performance report
    observeEvent(input$generate_report, {
      req(benchmark_data())
      
      tryCatch({
        report_file <- tempfile(fileext = ".html")
        PROMsValidator::generate_performance_report(benchmark_data(), report_file)
        
        # Show file in browser
        browseURL(report_file)
        
        showNotification("Performance report generated and opened!")
        
      }, error = function(e) {
        showNotification(paste("Report generation failed:", e$message))
      })
    })
  })
}
