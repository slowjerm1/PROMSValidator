# Quick validation test to check data structure and basic validation
library(dplyr)
library(yaml)

cat("=== Quick Validation Test ===\n\n")

# Load the synthetic data
cat("📂 Loading synthetic data...\n")
# Try relative to root first, then relative to test file
data_path <- "dashboard/data/synthetic_data_dirty.csv"
if (!file.exists(data_path)) {
  data_path <- "../../dashboard/data/synthetic_data_dirty.csv"
}

if (file.exists(data_path)) {
  synthetic_data <- read.csv(data_path)
}

cat("📊 Data Overview:\n")
cat("  - Records:", nrow(synthetic_data), "\n")
cat("  - Columns:", ncol(synthetic_data), "\n")
cat("  - Column names:", paste(colnames(synthetic_data), collapse = ", "), "\n\n")

# Check data ranges for each instrument
cat("🔍 Data Quality Check:\n")

# EQ-5D columns
eq5d_cols <- c("mobility", "self_care", "usual_activities", "pain", "anxiety")
cat("  EQ-5D ranges (should be 1-5):\n")
for (col in eq5d_cols) {
  if (col %in% colnames(synthetic_data)) {
    range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
    cat("    -", col, ":", range_vals[1], "-", range_vals[2], "\n")
  }
}

# VAS column
if ("vas" %in% colnames(synthetic_data)) {
  vas_range <- range(synthetic_data$vas, na.rm = TRUE)
  cat("    - VAS (0-100):", vas_range[1], "-", vas_range[2], "\n")
}

# PHQ-9 columns
phq9_cols <- paste0("phq", 1:9)
cat("  PHQ-9 ranges (should be 0-3):\n")
for (col in phq9_cols) {
  if (col %in% colnames(synthetic_data)) {
    range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
    cat("    -", col, ":", range_vals[1], "-", range_vals[2], "\n")
  }
}

# OKS columns
oks_cols <- paste0("oks", 1:12)
cat("  OKS ranges (should be 1-5):\n")
for (col in oks_cols) {
  if (col %in% colnames(synthetic_data)) {
    range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
    cat("    -", col, ":", range_vals[1], "-", range_vals[2], "\n")
  }
}

cat("\n🧪 Test Simple Validation Logic:\n")

# Test a few simple validation rules
test_results <- list()

# Test PHQ-9 range rule
phq9_data <- synthetic_data[, phq9_cols]
phq9_violations <- rowSums(sapply(phq9_data, function(x) x < 0 | x > 3)) > 0
test_results$phq9_range <- sum(phq9_violations)
cat("  PHQ-9 range violations (0-3):", test_results$phq9_range, "records\n")

# Test OKS range rule
oks_data <- synthetic_data[, oks_cols]
oks_violations <- rowSums(sapply(oks_data, function(x) x < 1 | x > 5, na.rm = TRUE)) > 0
test_results$oks_range <- sum(oks_violations)
cat("  OKS range violations (1-5):", test_results$oks_range, "records\n")

# Test EQ-5D range rule
eq5d_data <- synthetic_data[, eq5d_cols]
eq5d_violations <- rowSums(sapply(eq5d_data, function(x) x < 1 | x > 5, na.rm = TRUE)) > 0
test_results$eq5d_range <- sum(eq5d_violations)
cat("  EQ-5D range violations (1-5):", test_results$eq5d_range, "records\n")

# Test VAS range rule
if ("vas" %in% colnames(synthetic_data)) {
  vas_violations <- synthetic_data$vas < 0 | synthetic_data$vas > 100
  test_results$vas_range <- sum(vas_violations, na.rm = TRUE)
  cat("  VAS range violations (0-100):", test_results$vas_range, "records\n")
}

cat("\n✅ Quick validation test complete!\n")
cat("📊 Total basic violations found:", sum(unlist(test_results)), "\n")
