# =============================================================================
# Dashboard-Specific Test Data (12,500 Records)
# Optimized for dashboard demonstration and visualization
# =============================================================================

library(PROMsValidator)
library(dplyr)
library(readr)
library(lubridate)

# Set seed for reproducibility
set.seed(12345)

cat("=== Generating Dashboard Test Data (12,500 Records) ===\n")

generate_dashboard_data <- function(n_records = 12500) {
  cat("Generating dashboard-optimized synthetic dataset...\n")
  
  # Create realistic patient demographics
  patients <- data.frame(
    patient_id = paste0("DASH_", sprintf("%06d", 1:n_records)),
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
  dashboard_data <- cbind(
    patients,
    eq5d_data,
    phq9_data,
    oks_data,
    dates
  )
  
  # Add record_id
  dashboard_data$record_id <- paste0("REC_", sprintf("%06d", 1:n_records))
  
  cat("Generated", nrow(dashboard_data), "records with", ncol(dashboard_data), "columns\n")
  return(dashboard_data)
}

# Inject realistic errors for dashboard demonstration
inject_dashboard_errors <- function(data, error_rate = 0.08) {
  cat("Injecting realistic errors for dashboard demonstration...\n")
  
  n_records <- nrow(data)
  n_errors <- round(n_records * error_rate)
  error_indices <- sample(1:n_records, n_errors)
  
  # Inject errors
  for (i in error_indices) {
    error_type <- sample(c("eq5d_range", "phq9_range", "oks_range", "eq5d_logical"), 1)
    
    if (error_type == "eq5d_range") {
      col_to_corrupt <- sample(c("mobility", "self_care", "usual_activities", "pain", "anxiety"), 1)
      data[i, col_to_corrupt] <- sample(c(0, 6, 7), 1)
    } else if (error_type == "phq9_range") {
      col_to_corrupt <- sample(paste0("phq", 1:9), 1)
      data[i, col_to_corrupt] <- sample(c(-1, 4, 5), 1)
    } else if (error_type == "oks_range") {
      col_to_corrupt <- sample(paste0("oks", 1:12), 1)
      data[i, col_to_corrupt] <- sample(c(-1, 5, 6), 1)
    } else if (error_type == "eq5d_logical") {
      data[i, "mobility"] <- 5
      data[i, "self_care"] <- 1
    }
  }
  
  cat("Injected", n_errors, "errors (", round(error_rate * 100, 1), "%)\n")
  return(data)
}

# Generate dashboard data
dashboard_data <- generate_dashboard_data(12500)
dashboard_data <- inject_dashboard_errors(dashboard_data, 0.08)

# Save dashboard-specific data
saveRDS(dashboard_data, "dashboard/data/dashboard_test_data.rds")
write.csv(dashboard_data, "dashboard/data/dashboard_test_data.csv", row.names = FALSE)

cat("Dashboard test data saved to dashboard/data/\n")
cat("Ready for dashboard demonstration!\n")
