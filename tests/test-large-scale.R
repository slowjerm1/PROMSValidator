# =============================================================================
# Large-Scale Testing Data (50,000 Records)
# Optimized for comprehensive testing and performance evaluation
# =============================================================================

library(PROMsValidator)
library(dplyr)
library(readr)
library(lubridate)
library(microbenchmark)

# Set seed for reproducibility
set.seed(12345)

cat("=== Generating Large-Scale Test Data (50,000 Records) ===\n")

generate_large_test_data <- function(n_records = 50000) {
  cat("Generating large-scale synthetic dataset for testing...\n")
  
  # Create realistic patient demographics
  patients <- data.frame(
    patient_id = paste0("TEST_", sprintf("%06d", 1:n_records)),
    age = sample(18:85, n_records, replace = TRUE),
    gender = sample(c("M", "F"), n_records, replace = TRUE, prob = c(0.48, 0.52)),
    provider_id = sample(paste0("PROV_", sprintf("%03d", 1:100)), n_records, replace = TRUE),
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
  
  # Generate PHQ-9 responses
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
  large_data <- cbind(
    patients,
    eq5d_data,
    phq9_data,
    oks_data,
    dates
  )
  
  # Add record_id
  large_data$record_id <- paste0("REC_", sprintf("%06d", 1:n_records))
  
  cat("Generated", nrow(large_data), "records with", ncol(large_data), "columns\n")
  return(large_data)
}

# Inject errors for testing (5% out-of-range, 3% logical)
inject_test_errors <- function(data, out_of_range_rate = 0.05, logical_error_rate = 0.03) {
  cat("Injecting test errors for comprehensive evaluation...\n")
  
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
      col_to_corrupt <- sample(c("mobility", "self_care", "usual_activities", "pain", "anxiety"), 1)
      data[i, col_to_corrupt] <- sample(c(0, 6, 7, 99), 1)
      rule_id <- paste0("EQ5D_RAN_", sprintf("%03d", which(c("mobility", "self_care", "usual_activities", "pain", "anxiety") == col_to_corrupt)))
      
    } else if (error_type == "phq9_range") {
      col_to_corrupt <- sample(paste0("phq", 1:9), 1)
      data[i, col_to_corrupt] <- sample(c(-1, 4, 5, 99), 1)
      rule_id <- "PHQ9_RAN_001"
      
    } else if (error_type == "oks_range") {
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
      data[i, "mobility"] <- 5
      data[i, "self_care"] <- 1
      rule_id <- "EQ5D_LOG_001"
      description <- "Mobility=5 but self_care=1 (inconsistent)"
      
    } else if (error_type == "phq9_logical") {
      data[i, "phq9"] <- 3
      data[i, "phq_total_pre"] <- 8
      rule_id <- "PHQ9_LOG_006"
      description <- "Suicidal thoughts with low depression score"
      
    } else if (error_type == "oks_logical") {
      data[i, "oks_total_pre"] <- 45
      data[i, "oks_total_post"] <- 35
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

# Performance testing function
test_performance <- function(test_data, ground_truth) {
  cat("\n=== Large-Scale Performance Testing ===\n")
  
  # Test different subset sizes
  test_sizes <- c(1000, 5000, 10000, 25000, 50000)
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
    subset_data <- test_data[1:size, ]
    
    # Run microbenchmark
    benchmark_result <- microbenchmark(
      validate_proms_data(subset_data, return_type = "full"),
      times = ifelse(size <= 10000, 5, 3),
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
    
    cat("  Mean time:", round(mean(benchmark_result$time), 2), "ms")
    cat("  SD time:", round(sd(benchmark_result$time), 2), "ms\n")
  }
  
  # Calculate throughput
  performance_results$throughput_rps <- performance_results$size / (performance_results$mean_time_ms / 1000)
  
  cat("\n--- Performance Results ---\n")
  for (i in 1:nrow(performance_results)) {
    cat(sprintf("%5d records: %8.2f ±%6.2f ms (%6.0f records/sec)\n",
                performance_results$size[i],
                performance_results$mean_time_ms[i],
                performance_results$sd_time_ms[i],
                performance_results$throughput_rps[i]))
  }
  
  return(performance_results)
}

# Generate large test data
large_test_data <- generate_large_test_data(50000)
result <- inject_test_errors(large_test_data, 0.05, 0.03)
test_data <- result$data
ground_truth <- result$ground_truth

# Save large test data
if (!dir.exists("../dashboard/data")) {
  dir.create("../dashboard/data", recursive = TRUE)
}
saveRDS(test_data, "../dashboard/data/large_test_data_50000.rds")
saveRDS(ground_truth, "../dashboard/data/large_test_ground_truth_50000.rds")
write.csv(test_data, "../dashboard/data/large_test_data_50000.csv", row.names = FALSE)

# Run performance testing
performance_results <- test_performance(test_data, ground_truth)

# Save performance results
saveRDS(performance_results, "../dashboard/data/large_scale_performance_results.rds")

cat("\nLarge-scale test data saved to dashboard/data/\n")
cat("Performance testing complete!\n")
cat("Ready for comprehensive testing with 50,000 records!\n")
