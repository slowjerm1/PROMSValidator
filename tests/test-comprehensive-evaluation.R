# =============================================================================
# Comprehensive PROMsValidator Evaluation (Simplified)
# Synthea-generated dataset: 12,500 records with 5% out-of-range, 3% logical errors
# Measures: detection accuracy (precision, recall, F1) and computational performance
# =============================================================================

library(PROMsValidator)
library(dplyr)
library(microbenchmark)
library(ggplot2)
library(readr)
library(lubridate)

# Set seed for reproducibility
set.seed(12345)

cat("=== PROMsValidator Comprehensive Evaluation ===\n")
cat("Dataset: 50,000 Large-scale test records\n")
cat("Error injection: 5% out-of-range, 3% logical errors\n\n")

# =============================================================================
# 1. Generate Synthea-style Synthetic Dataset
# =============================================================================

generate_synthea_dataset <- function(n_records = 12500) {
  cat("Generating Synthea-style synthetic dataset...\n")
  
  # Create realistic patient demographics
  patients <- data.frame(
    patient_id = paste0("SYN_", sprintf("%06d", 1:n_records)),
    age = sample(18:85, n_records, replace = TRUE),
    gender = sample(c("M", "F"), n_records, replace = TRUE, prob = c(0.48, 0.52)),
    provider_id = sample(paste0("PROV_", sprintf("%03d", 1:50)), n_records, replace = TRUE),
    stringsAsFactors = FALSE
  )
  
  # Generate EQ-5D-5L responses (realistic distribution)
  eq5d_data <- data.frame(
    mobility = sample(1:5, n_records, replace = TRUE, prob = c(0.3, 0.25, 0.2, 0.15, 0.1)),
    self_care = sample(1:5, n_records, replace = TRUE, prob = c(0.35, 0.25, 0.2, 0.12, 0.08)),
    usual_activities = sample(1:5, n_records, replace = TRUE, prob = c(0.28, 0.27, 0.22, 0.13, 0.1)),
    pain = sample(1:5, n_records, replace = TRUE, prob = c(0.25, 0.25, 0.25, 0.15, 0.1)),
    anxiety = sample(1:5, n_records, replace = TRUE, prob = c(0.3, 0.25, 0.2, 0.15, 0.1)),
    vas = round(rnorm(n_records, mean = 65, sd = 20)),
    stringsAsFactors = FALSE
  )
  
  # Clamp VAS to valid range
  eq5d_data$vas <- pmax(0, pmin(100, eq5d_data$vas))
  
  # Generate PHQ-9 responses (depression distribution)
  phq9_data <- data.frame(
    phq1 = sample(0:3, n_records, replace = TRUE, prob = c(0.4, 0.3, 0.2, 0.1)),
    phq2 = sample(0:3, n_records, replace = TRUE, prob = c(0.35, 0.3, 0.25, 0.1)),
    phq3 = sample(0:3, n_records, replace = TRUE, prob = c(0.3, 0.3, 0.25, 0.15)),
    phq4 = sample(0:3, n_records, replace = TRUE, prob = c(0.35, 0.25, 0.25, 0.15)),
    phq5 = sample(0:3, n_records, replace = TRUE, prob = c(0.4, 0.25, 0.2, 0.15)),
    phq6 = sample(0:3, n_records, replace = TRUE, prob = c(0.3, 0.3, 0.25, 0.15)),
    phq7 = sample(0:3, n_records, replace = TRUE, prob = c(0.35, 0.3, 0.2, 0.15)),
    phq8 = sample(0:3, n_records, replace = TRUE, prob = c(0.3, 0.25, 0.25, 0.2)),
    phq9 = sample(0:3, n_records, replace = TRUE, prob = c(0.4, 0.3, 0.2, 0.1)),
    stringsAsFactors = FALSE
  )
  
  # Calculate PHQ-9 totals and severity
  phq9_data$phq_total_pre <- rowSums(phq9_data)
  phq9_data$phq_severity_pre <- case_when(
    phq9_data$phq_total_pre <= 4 ~ "minimal",
    phq9_data$phq_total_pre <= 9 ~ "mild",
    phq9_data$phq_total_pre <= 14 ~ "moderate",
    phq9_data$phq_total_pre <= 19 ~ "moderately severe",
    TRUE ~ "severe"
  )
  
  # Generate Oxford Knee Score responses
  oks_data <- data.frame(
    oks1 = sample(0:4, n_records, replace = TRUE, prob = c(0.15, 0.2, 0.25, 0.25, 0.15)),
    oks2 = sample(0:4, n_records, replace = TRUE, prob = c(0.1, 0.2, 0.3, 0.25, 0.15)),
    oks3 = sample(0:4, n_records, replace = TRUE, prob = c(0.12, 0.18, 0.28, 0.27, 0.15)),
    oks4 = sample(0:4, n_records, replace = TRUE, prob = c(0.15, 0.2, 0.25, 0.25, 0.15)),
    oks5 = sample(0:4, n_records, replace = TRUE, prob = c(0.1, 0.15, 0.3, 0.3, 0.15)),
    oks6 = sample(0:4, n_records, replace = TRUE, prob = c(0.12, 0.18, 0.28, 0.27, 0.15)),
    oks7 = sample(0:4, n_records, replace = TRUE, prob = c(0.15, 0.2, 0.25, 0.25, 0.15)),
    oks8 = sample(0:4, n_records, replace = TRUE, prob = c(0.1, 0.2, 0.3, 0.25, 0.15)),
    oks9 = sample(0:4, n_records, replace = TRUE, prob = c(0.12, 0.18, 0.28, 0.27, 0.15)),
    oks10 = sample(0:4, n_records, replace = TRUE, prob = c(0.15, 0.2, 0.25, 0.25, 0.15)),
    oks11 = sample(0:4, n_records, replace = TRUE, prob = c(0.1, 0.15, 0.3, 0.3, 0.15)),
    oks12 = sample(0:4, n_records, replace = TRUE, prob = c(0.12, 0.18, 0.28, 0.27, 0.15)),
    stringsAsFactors = FALSE
  )
  
  # Calculate OKS totals
  oks_data$oks_total_pre <- rowSums(oks_data)
  
  # Generate dates
  dates <- data.frame(
    date_pre = sample(seq(as.Date("2023-01-01"), as.Date("2024-06-01"), by = "day"), n_records, replace = TRUE),
    date_post = NA,
    stringsAsFactors = FALSE
  )
  
  # Generate post-operative dates (6 months follow-up)
  dates$date_post <- dates$date_pre + sample(150:210, n_records, replace = TRUE)
  
  # Combine all data
  synthetic_data <- cbind(
    patients,
    eq5d_data,
    phq9_data,
    oks_data,
    dates
  )
  
  # Add record_id
  synthetic_data$record_id <- paste0("REC_", sprintf("%06d", 1:n_records))
  
  cat("Generated", nrow(synthetic_data), "records with", ncol(synthetic_data), "columns\n")
  return(synthetic_data)
}

# =============================================================================
# 2. Inject Errors (5% out-of-range, 3% logical)
# =============================================================================

inject_errors <- function(data, out_of_range_rate = 0.05, logical_error_rate = 0.03) {
  cat("Injecting errors...\n")
  cat("Target: 5% out-of-range, 3% logical errors\n")
  
  n_records <- nrow(data)
  ground_truth <- data.frame(
    record_id = character(),
    error_type = character(),
    rule_id = character(),
    description = character(),
    stringsAsFactors = FALSE
  )
  
  # 5% out-of-range errors
  n_oor <- round(n_records * out_of_range_rate)
  oor_indices <- sample(1:n_records, n_oor)
  
  for (i in oor_indices) {
    error_type <- sample(c("eq5d_range", "phq9_range", "oks_range"), 1)
    
    if (error_type == "eq5d_range") {
      # Inject EQ-5D range errors
      col_to_corrupt <- sample(c("mobility", "self_care", "usual_activities", "pain", "anxiety"), 1)
      data[i, col_to_corrupt] <- sample(c(0, 6, 7, 99), 1)
      rule_id <- paste0("EQ5D_RAN_", sprintf("%03d", which(c("mobility", "self_care", "usual_activities", "pain", "anxiety") == col_to_corrupt)))
      
    } else if (error_type == "phq9_range") {
      # Inject PHQ-9 range errors
      col_to_corrupt <- sample(paste0("phq", 1:9), 1)
      data[i, col_to_corrupt] <- sample(c(-1, 4, 5, 99), 1)
      rule_id <- "PHQ9_RAN_001"
      
    } else if (error_type == "oks_range") {
      # Inject OKS range errors
      col_to_corrupt <- sample(paste0("oks", 1:12), 1)
      data[i, col_to_corrupt] <- sample(c(-1, 5, 6, 99), 1)
      rule_id <- "OKS_RAN_001"
    }
    
    ground_truth <- rbind(ground_truth, data.frame(
      record_id = data$record_id[i],
      error_type = "out_of_range",
      rule_id = rule_id,
      description = paste("Injected out-of-range error in", col_to_corrupt),
      stringsAsFactors = FALSE
    ))
  }
  
  # 3% logical errors
  n_logical <- round(n_records * logical_error_rate)
  logical_indices <- sample(setdiff(1:n_records, oor_indices), n_logical)
  
  for (i in logical_indices) {
    error_type <- sample(c("eq5d_logical", "phq9_logical", "oks_logical"), 1)
    
    if (error_type == "eq5d_logical") {
      # Inject EQ-5D logical inconsistency
      data[i, "mobility"] <- 5  # Unable to walk
      data[i, "self_care"] <- 1  # No self-care problems
      rule_id <- "EQ5D_LOG_001"
      description <- "Mobility=5 but self_care=1 (inconsistent)"
      
    } else if (error_type == "phq9_logical") {
      # Inject PHQ-9 logical inconsistency
      data[i, "phq9"] <- 3  # Suicidal thoughts
      data[i, "phq_total_pre"] <- 8  # But low total score
      rule_id <- "PHQ9_LOG_006"
      description <- "Suicidal thoughts with low depression score"
      
    } else if (error_type == "oks_logical") {
      # Inject OKS logical inconsistency
      data[i, "oks_total_pre"] <- 45  # High pre-op score
      data[i, "oks_total_post"] <- 35  # Worse post-op score
      rule_id <- "OKS_TEM_001"
      description <- "Post-op score worse than pre-op"
    }
    
    ground_truth <- rbind(ground_truth, data.frame(
      record_id = data$record_id[i],
      error_type = "logical",
      rule_id = rule_id,
      description = description,
      stringsAsFactors = FALSE
    ))
  }
  
  cat("Injected", n_oor, "out-of-range errors and", n_logical, "logical errors\n")
  cat("Total error rate:", round((n_oor + n_logical) / n_records * 100, 2), "%\n")
  
  return(list(data = data, ground_truth = ground_truth))
}

# =============================================================================
# 3. Detection Accuracy Evaluation
# =============================================================================

evaluate_detection_accuracy <- function(data, ground_truth) {
  cat("\n=== Detection Accuracy Evaluation ===\n")
  
  # Run validation
  cat("Running PROMsValidator...\n")
  start_time <- Sys.time()
  validation_results <- validate_proms_data(data, return_type = "full")
  end_time <- Sys.time()
  
  # Extract detected violations
  detected_violations <- validation_results$detailed_violations
  
  cat("Validation completed in", round(as.numeric(end_time - start_time, units = "secs"), 3), "seconds\n")
  cat("Detected", nrow(detected_violations), "violations\n")
  cat("Ground truth contains", nrow(ground_truth), "injected errors\n")
  
  # Calculate accuracy metrics
  # True positives: correctly identified injected errors
  tp <- sum(ground_truth$record_id %in% detected_violations$record_id)
  
  # False positives: violations not in ground truth
  fp <- nrow(detected_violations) - tp
  
  # False negatives: injected errors not detected
  fn <- nrow(ground_truth) - tp
  
  # True negatives: correct records with no violations
  tn <- nrow(data) - nrow(ground_truth) - fp
  
  # Calculate metrics
  precision <- ifelse(tp + fp > 0, tp / (tp + fp), 0)
  recall <- ifelse(tp + fn > 0, tp / (tp + fn), 0)
  f1_score <- ifelse(precision + recall > 0, 2 * (precision * recall) / (precision + recall), 0)
  specificity <- ifelse(tn + fp > 0, tn / (tn + fp), 0)
  
  # Print results
  cat("\n--- Detection Accuracy Results ---\n")
  cat("True Positives (TP):", tp, "\n")
  cat("False Positives (FP):", fp, "\n")
  cat("False Negatives (FN):", fn, "\n")
  cat("True Negatives (TN):", tn, "\n")
  cat("\n")
  cat("Precision:", round(precision * 100, 2), "%\n")
  cat("Recall (Sensitivity):", round(recall * 100, 2), "%\n")
  cat("F1 Score:", round(f1_score * 100, 2), "%\n")
  cat("Specificity:", round(specificity * 100, 2), "%\n")
  
  # Per-type accuracy
  oor_detected <- detected_violations[detected_violations$record_id %in% 
                                       ground_truth[ground_truth$error_type == "out_of_range", "record_id"], ]
  logical_detected <- detected_violations[detected_violations$record_id %in% 
                                           ground_truth[ground_truth$error_type == "logical", "record_id"], ]
  
  oor_tp <- nrow(ground_truth[ground_truth$error_type == "out_of_range", ]) - 
            nrow(setdiff(ground_truth[ground_truth$error_type == "out_of_range", "record_id"], oor_detected$record_id))
  logical_tp <- nrow(ground_truth[ground_truth$error_type == "logical", ]) - 
                nrow(setdiff(ground_truth[ground_truth$error_type == "logical", "record_id"], logical_detected$record_id))
  
  cat("\n--- Per-Type Accuracy ---\n")
  cat("Out-of-Range Detection:\n")
  cat("  Precision:", round(ifelse(nrow(oor_detected) > 0, oor_tp / nrow(oor_detected), 0) * 100, 2), "%\n")
  cat("  Recall:", round(ifelse(nrow(ground_truth[ground_truth$error_type == "out_of_range", ]) > 0, 
                               oor_tp / nrow(ground_truth[ground_truth$error_type == "out_of_range", ]), 0) * 100, 2), "%\n")
  
  cat("Logical Error Detection:\n")
  cat("  Precision:", round(ifelse(nrow(logical_detected) > 0, logical_tp / nrow(logical_detected), 0) * 100, 2), "%\n")
  cat("  Recall:", round(ifelse(nrow(ground_truth[ground_truth$error_type == "logical", ]) > 0, 
                               logical_tp / nrow(ground_truth[ground_truth$error_type == "logical", ]), 0) * 100, 2), "%\n")
  
  return(list(
    overall = list(precision = precision, recall = recall, f1 = f1_score, specificity = specificity),
    confusion = list(tp = tp, fp = fp, fn = fn, tn = tn),
    per_type = list(
      out_of_range = list(detected = nrow(oor_detected), true_positives = oor_tp),
      logical = list(detected = nrow(logical_detected), true_positives = logical_tp)
    ),
    validation_time = as.numeric(end_time - start_time, units = "secs")
  ))
}

# =============================================================================
# 4. Computational Performance Evaluation
# =============================================================================

evaluate_performance <- function(base_data) {
  cat("\n=== Computational Performance Evaluation ===\n")
  
  # Test different dataset sizes
  test_sizes <- c(1000, 2500, 5000, 10000, 12500, 25000, 50000)
  performance_results <- data.frame(
    size = integer(),
    mean_time_ms = numeric(),
    sd_time_ms = numeric(),
    min_time_ms = numeric(),
    max_time_ms = numeric(),
    stringsAsFactors = FALSE
  )
  
  cat("Testing performance across dataset sizes...\n")
  
  for (size in test_sizes) {
    cat("Testing", size, "records...\n")
    
    # Sample subset of data
    if (size <= nrow(base_data)) {
      test_data <- base_data[1:size, ]
    } else {
      # Duplicate data if needed for larger sizes
      test_data <- do.call(rbind, replicate(ceiling(size / nrow(base_data)), base_data, simplify = FALSE))[1:size, ]
    }
    
    # Run microbenchmark
    benchmark_result <- microbenchmark(
      validate_proms_data(test_data, return_type = "full"),
      times = ifelse(size <= 5000, 10, ifelse(size <= 12500, 5, 3)),
      unit = "ms"
    )
    
    # Store results
    performance_results <- rbind(performance_results, data.frame(
      size = size,
      mean_time_ms = mean(benchmark_result$time),
      sd_time_ms = sd(benchmark_result$time),
      min_time_ms = min(benchmark_result$time),
      max_time_ms = max(benchmark_result$time),
      stringsAsFactors = FALSE
    ))
    
    cat("  Mean time:", round(mean(benchmark_result$time), 2), "ms\n")
  }
  
  # Calculate throughput (records per second)
  performance_results$throughput_rps <- performance_results$size / (performance_results$mean_time_ms / 1000)
  
  cat("\n--- Performance Results ---\n")
  for (i in 1:nrow(performance_results)) {
    cat(sprintf("%5d records: %6.2f ms (%6.0f records/sec)\n",
                performance_results$size[i],
                performance_results$mean_time_ms[i],
                performance_results$throughput_rps[i]))
  }
  
  return(performance_results)
}

# =============================================================================
# 5. Generate Performance Plots
# =============================================================================

generate_performance_plots <- function(performance_results) {
  cat("\nGenerating performance plots...\n")
  
  # Runtime vs Dataset Size
  p1 <- ggplot(performance_results, aes(x = size, y = mean_time_ms)) +
    geom_point(size = 3, color = "blue") +
    geom_line(color = "blue", size = 1) +
    geom_ribbon(aes(ymin = mean_time_ms - sd_time_ms, ymax = mean_time_ms + sd_time_ms), 
                alpha = 0.2, fill = "blue") +
    scale_x_log10() +
    scale_y_log10() +
    labs(
      title = "PROMsValidator Runtime Performance",
      x = "Dataset Size (records, log scale)",
      y = "Runtime (ms, log scale)"
    ) +
    theme_minimal() +
    theme(plot.title = element_text(hjust = 0.5, size = 14, face = "bold"))
  
  # Throughput vs Dataset Size
  p2 <- ggplot(performance_results, aes(x = size, y = throughput_rps)) +
    geom_point(size = 3, color = "darkgreen") +
    geom_line(color = "darkgreen", size = 1) +
    scale_x_log10() +
    labs(
      title = "PROMsValidator Throughput Performance",
      x = "Dataset Size (records, log scale)",
      y = "Throughput (records/second)"
    ) +
    theme_minimal() +
    theme(plot.title = element_text(hjust = 0.5, size = 14, face = "bold"))
  
  # Save plots
  if (!dir.exists("../dashboard/data")) {
    dir.create("../dashboard/data", recursive = TRUE)
  }
  
  ggsave("../dashboard/data/runtime_performance.png", p1, width = 10, height = 6, dpi = 300)
  ggsave("../dashboard/data/throughput_performance.png", p2, width = 10, height = 6, dpi = 300)
  
  cat("Performance plots saved to dashboard/data/\n")
  return(list(runtime = p1, throughput = p2))
}

# =============================================================================
# 6. Main Evaluation
# =============================================================================

# Run complete evaluation
main_evaluation <- function() {
  cat("Starting comprehensive PROMsValidator evaluation...\n\n")
  
  # Use existing large dataset instead of generating new data
  cat("Loading existing large-scale test dataset (50,000 records)...\n")
  
  if (file.exists("../dashboard/data/large_test_data_50000.rds")) {
    test_data <- readRDS("../dashboard/data/large_test_data_50000.rds")
    ground_truth <- readRDS("../dashboard/data/large_test_ground_truth_50000.rds")
    cat("Successfully loaded 50,000 records with ground truth\n")
  } else {
    # Fallback: generate 50,000 records if file doesn't exist
    cat("Large dataset not found, generating 50,000 records...\n")
    synthetic_data <- generate_synthea_dataset(50000)
    result <- inject_errors(synthetic_data, 0.05, 0.03)
    test_data <- result$data
    ground_truth <- result$ground_truth
    
    # Save for future use
    if (!dir.exists("../dashboard/data")) {
      dir.create("../dashboard/data", recursive = TRUE)
    }
    saveRDS(test_data, "../dashboard/data/large_test_data_50000.rds")
    saveRDS(ground_truth, "../dashboard/data/large_test_ground_truth_50000.rds")
    cat("Generated and saved 50,000 records\n")
  }
  
  # Evaluate detection accuracy
  accuracy_results <- evaluate_detection_accuracy(test_data, ground_truth)
  
  # Evaluate computational performance
  performance_results <- evaluate_performance(test_data)
  
  # Generate plots
  plots <- generate_performance_plots(performance_results)
  
  # Save comprehensive report
  report <- list(
    dataset_info = list(
      total_records = nrow(test_data),
      injected_errors = nrow(ground_truth),
      out_of_range_errors = nrow(ground_truth[ground_truth$type == "out_of_range", ]),
      logical_errors = nrow(ground_truth[ground_truth$type == "logical", ])
    ),
    accuracy = accuracy_results,
    performance = performance_results
  )
  
  saveRDS(report, "../dashboard/data/comprehensive_evaluation_report.rds")
  
  cat("\n=== Evaluation Complete ===\n")
  cat("Report saved to dashboard/data/comprehensive_evaluation_report.rds\n")
  cat("Performance plots saved to dashboard/data/\n")
  
  return(report)
}

# Run evaluation
report <- main_evaluation()

# If you want to run tests with existing data instead of generating new data:
# Uncomment the lines below:
# if (file.exists("../dashboard/data/synthea_test_data.rds")) {
#   test_data <- readRDS("../dashboard/data/synthea_test_data.rds")
#   ground_truth <- readRDS("../dashboard/data/synthea_ground_truth.rds")
#   # Run evaluation on existing data
#   accuracy_results <- evaluate_detection_accuracy(test_data, ground_truth)
#   performance_results <- evaluate_performance(test_data)
#   cat("Using existing synthea test data...\n")
# }
