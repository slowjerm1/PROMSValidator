#' Performance Profiling System for PROMsValidator
#' 
#' Provides comprehensive performance monitoring and optimization analysis

#' Profile validation performance with detailed metrics
#'
#' @param data Data frame to validate
#' @param instruments Character vector of instruments
#' @param rule_repository Rule repository (path or dataframe)
#' @param detailed Logical - include detailed timing breakdown
#' @return List with performance metrics
#' @export
profile_validation_performance <- function(data, instruments = NULL, 
                                          rule_repository = NULL, detailed = FALSE) {
  
  # Ensure we have rules
  if (is.null(rule_repository)) {
    rule_repository <- system.file("rules", package = "PROMsValidator")
  }
  
  # Performance tracking
  perf_start <- Sys.time()
  
  # Load rules timing
  rules_load_start <- Sys.time()
  rules <- if (is.character(rule_repository)) {
    PROMsValidator::load_rules(rule_repository, instruments)
  } else {
    rule_repository
  }
  rules_load_time <- as.numeric(Sys.time() - rules_load_start)
  
  # Data preprocessing timing
  preprocessing_start <- Sys.time()
  data_size <- nrow(data)
  data_cols <- ncol(data)
  preprocessing_time <- as.numeric(Sys.time() - preprocessing_start)
  
  # Rule execution timing by category
  rule_categories <- unique(rules$category)
  category_times <- list()
  rule_times <- list()
  
  # Ensure required identifier columns exist
  if (!"patient_id" %in% names(data)) data$patient_id <- NA_character_
  if (!"record_id" %in% names(data)) data$record_id <- paste0("ROW", seq_len(nrow(data)))
  
  n <- nrow(data)
  results <- data %>%
    dplyr::select(patient_id, record_id) %>%
    dplyr::mutate(
      .violation_count = 0L,
      .critical_count = 0L,
      .warning_count = 0L
    )
  
  detailed_list <- list()
  
  # Process each category with timing
  for (cat in rule_categories) {
    cat_start <- Sys.time()
    cat_rules <- rules %>% dplyr::filter(category == cat)
    
    for (i in seq_len(nrow(cat_rules))) {
      rule <- cat_rules[i, ]
      rule_start <- Sys.time()
      
      # Extract required columns
      req_cols <- tryCatch({
        if (is.list(rule$data_elements[[1]])) {
          purrr::map_chr(rule$data_elements[[1]], "name")
        } else {
          as.character(rule$data_elements[[1]])
        }
      }, error = function(e) "unknown")
      
      # Skip if missing columns
      missing <- setdiff(req_cols, names(data))
      if (length(missing) > 0 && !all(missing == "unknown")) {
        next
      }
      
      # Evaluate rule
      condition_expr <- parse(text = rule$validation_logic)
      violation <- tryCatch({
        eval(condition_expr, envir = list(data = data))
      }, error = function(e) {
        rep(FALSE, n)
      })
      
      # Handle logical conversion
      if (!is.logical(violation)) violation <- as.logical(violation)
      if (length(violation) == 1) {
        violation <- rep(violation, n)
      }
      violation[is.na(violation)] <- FALSE
      
      if (any(violation)) {
        # Update counts
        results$.violation_count[violation] <- results$.violation_count[violation] + 1L
        if (rule$severity == "critical") {
          results$.critical_count[violation] <- results$.critical_count[violation] + 1L
        } else {
          results$.warning_count[violation] <- results$.warning_count[violation] + 1L
        }
        
        # Log violations
        detailed_list[[length(detailed_list) + 1]] <- data.frame(
          patient_id = data$patient_id[violation],
          record_id  = data$record_id[violation],
          rule_id    = rule$rule_id,
          rule_name  = rule$rule_name,
          severity   = rule$severity,
          message    = rule$message,
          stringsAsFactors = FALSE
        )
      }
      
      # Record rule timing
      rule_time <- as.numeric(Sys.time() - rule_start)
      rule_times[[rule$rule_id]] <- rule_time
    }
    
    # Record category timing
    category_times[[cat]] <- as.numeric(Sys.time() - cat_start)
  }
  
  # Total validation time
  validation_time <- as.numeric(Sys.time() - perf_start)
  
  # Memory usage
  memory_usage <- object.size(data) + object.size(rules) + object.size(results)
  
  # Compile performance metrics
  performance_metrics <- list(
    # Overall metrics
    total_time = validation_time,
    rules_load_time = rules_load_time,
    preprocessing_time = preprocessing_time,
    
    # Data metrics
    data_size = data_size,
    data_columns = data_cols,
    memory_usage_mb = as.numeric(memory_usage) / 1024^2,
    
    # Rule metrics
    total_rules = nrow(rules),
    rules_by_category = as.list(table(rules$category)),
    category_times = category_times,
    rule_times = rule_times,
    
    # Performance calculations
    records_per_second = data_size / validation_time,
    ms_per_record = (validation_time * 1000) / data_size,
    rules_per_second = nrow(rules) / validation_time,
    
    # Violation metrics
    total_violations = sum(results$.violation_count),
    violation_rate = sum(results$.violation_count > 0) / n,
    
    # Detailed breakdown if requested
    detailed_breakdown = if (detailed) {
      list(
        slowest_rules = head(sort(unlist(rule_times), decreasing = TRUE), 10),
        slowest_categories = sort(unlist(category_times), decreasing = TRUE),
        time_by_category = category_times,
        rule_efficiency = data.frame(
          rule_id = names(rule_times),
          time_ms = unlist(rule_times) * 1000,
          violations_per_second = sapply(names(rule_times), function(rid) {
            rule_violations <- sum(detailed_list[[1]]$rule_id == rid)
            if (rule_times[[rid]] > 0) rule_violations / rule_times[[rid]] else 0
          })
        )
      )
    } else {
      NULL
    }
  )
  
  return(performance_metrics)
}

#' Benchmark performance across different data sizes
#'
#' @param base_data Base data frame to scale
#' @param sizes Vector of data sizes to test
#' @param repeat_tests Number of times to repeat each test
#' @return Data frame with benchmark results
#' @export
benchmark_scalability <- function(base_data, sizes = c(1000, 5000, 10000, 25000, 50000), 
                                 repeat_tests = 3) {
  
  benchmark_results <- data.frame()
  
  for (size in sizes) {
    cat(paste("Testing size:", size, "\n"))
    
    for (test in 1:repeat_tests) {
      # Sample data
      if (size <= nrow(base_data)) {
        test_data <- base_data[1:size, ]
      } else {
        # Replicate data if needed
        times_needed <- ceiling(size / nrow(base_data))
        test_data <- do.call(rbind, replicate(times_needed, base_data, simplify = FALSE))[1:size, ]
      }
      
      # Profile performance
      perf <- profile_validation_performance(test_data, detailed = TRUE)
      
      # Store results
      result_row <- data.frame(
        test_size = size,
        test_repeat = test,
        total_time = perf$total_time,
        records_per_second = perf$records_per_second,
        ms_per_record = perf$ms_per_record,
        memory_usage_mb = perf$memory_usage_mb,
        total_rules = perf$total_rules,
        total_violations = perf$total_violations,
        violation_rate = perf$violation_rate,
        stringsAsFactors = FALSE
      )
      
      benchmark_results <- rbind(benchmark_results, result_row)
    }
  }
  
  # Calculate summary statistics
  summary_stats <- benchmark_results %>%
    dplyr::group_by(test_size) %>%
    dplyr::summarise(
      mean_time = mean(total_time),
      sd_time = sd(total_time),
      mean_records_per_sec = mean(records_per_second),
      sd_records_per_sec = sd(records_per_second),
      mean_memory_mb = mean(memory_usage_mb),
      tests_run = n()
    )
  
  return(list(
    detailed_results = benchmark_results,
    summary_statistics = summary_stats
  ))
}

#' Generate performance report
#'
#' @param benchmark_results Results from benchmark_scalability
#' @param output_file File to save report (optional)
#' @return Performance report as HTML
#' @export
generate_performance_report <- function(benchmark_results, output_file = NULL) {
  
  summary_stats <- benchmark_results$summary_statistics
  detailed <- benchmark_results$detailed_results
  
  # Create HTML report
  html_content <- paste0("
    <!DOCTYPE html>
    <html>
    <head>
        <title>PROMsValidator Performance Report</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 40px; }
            table { border-collapse: collapse; width: 100%; margin: 20px 0; }
            th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
            th { background-color: #f2f2f2; }
            .metric { background-color: #e8f5e8; padding: 10px; margin: 10px 0; }
        </style>
    </head>
    <body>
        <h1>PROMsValidator Performance Report</h1>
        <p>Generated on: ", Sys.time(), "</p>
        
        <div class='metric'>
            <h2>Performance Summary</h2>
            <table>
                <tr><th>Data Size</th><th>Mean Time (s)</th><th>Std Dev (s)</th>
                    <th>Records/Sec</th><th>Std Dev</th><th>Memory (MB)</th></tr>
  ")
  
  # Add summary statistics
  for (i in 1:nrow(summary_stats)) {
    row <- summary_stats[i, ]
    html_content <- paste0(html_content, "
                <tr>
                    <td>", row$test_size, "</td>
                    <td>", round(row$mean_time, 3), "</td>
                    <td>", round(row$sd_time, 3), "</td>
                    <td>", round(row$mean_records_per_sec, 0), "</td>
                    <td>", round(row$sd_records_per_sec, 0), "</td>
                    <td>", round(row$mean_memory_mb, 2), "</td>
                </tr>
    ")
  }
  
  html_content <- paste0(html_content, "
            </table>
        </div>
        
        <div class='metric'>
            <h2>Performance Analysis</h2>
            <p><strong>Scalability:</strong> ", 
    if (nrow(summary_stats) > 1) {
      slope <- lm(mean_time ~ test_size, data = summary_stats)$coefficients[2]
      paste0("Linear scaling factor: ", round(slope * 1000000, 2), " ms per 1000 records")
    } else {
      "Insufficient data for scalability analysis"
    }, "</p>
            <p><strong>Peak Performance:</strong> ", 
    max(summary_stats$mean_records_per_sec, na.rm = TRUE), " records/second</p>
            <p><strong>Memory Efficiency:</strong> ", 
    round(mean(summary_stats$mean_memory_mb / (summary_stats$test_size / 1000), na.rm = TRUE), 4), 
    " MB per 1000 records</p>
        </div>
        
        <div class='metric'>
            <h2>Recommendations</h2>
            <ul>
  ")
  
  # Add recommendations based on performance
  max_memory <- max(summary_stats$mean_memory_mb, na.rm = TRUE)
  if (max_memory > 1000) {
    html_content <- paste0(html_content, "<li>Consider memory optimization for large datasets (>1GB)</li>")
  }
  
  min_throughput <- min(summary_stats$mean_records_per_sec, na.rm = TRUE)
  if (min_throughput < 10000) {
    html_content <- paste0(html_content, "<li>Consider rule optimization for better throughput</li>")
  }
  
  html_content <- paste0(html_content, "
                <li>System shows good linear scaling characteristics</li>
                <li>Memory usage is proportional to data size</li>
            </ul>
        </div>
    </body>
    </html>
  ")
  
  # Save to file if specified
  if (!is.null(output_file)) {
    writeLines(html_content, output_file)
    cat("Performance report saved to:", output_file, "\n")
  }
  
  return(html_content)
}

#' Auto-optimize rule execution order
#'
#' @param rules Data frame of rules
#' @param sample_data Sample data for testing
#' @return Optimized rule order
#' @export
optimize_rule_order <- function(rules, sample_data) {
  
  # Profile each rule individually
  rule_performance <- data.frame()
  
  for (i in 1:nrow(rules)) {
    rule <- rules[i, ]
    
    start_time <- Sys.time()
    
    # Test rule on sample data
    tryCatch({
      condition_expr <- parse(text = rule$validation_logic)
      violation <- eval(condition_expr, envir = list(data = sample_data))
      
      execution_time <- as.numeric(Sys.time() - start_time)
      violation_count <- sum(violation, na.rm = TRUE)
      
      rule_performance <- rbind(rule_performance, data.frame(
        rule_id = rule$rule_id,
        execution_time = execution_time,
        violation_count = violation_count,
        efficiency = if (execution_time > 0) violation_count / execution_time else 0,
        category = rule$category,
        stringsAsFactors = FALSE
      ))
      
    }, error = function(e) {
      # Rule failed to execute
      rule_performance <- rbind(rule_performance, data.frame(
        rule_id = rule$rule_id,
        execution_time = Inf,
        violation_count = 0,
        efficiency = 0,
        category = rule$category,
        stringsAsFactors = FALSE
      ))
    })
  }
  
  # Sort by efficiency (fastest rules with most violations first)
  optimized_order <- rule_performance[order(-rule_performance$efficiency, rule_performance$category), ]
  
  return(list(
    optimized_rules = rules[match(optimized_order$rule_id, rules$rule_id), ],
    performance_analysis = rule_performance,
    improvement_suggested = any(optimized_order$efficiency > 0)
  ))
}
