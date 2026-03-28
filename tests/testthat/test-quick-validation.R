# Quick validation test to check data structure and basic validation
library(dplyr)
library(yaml)

test_that("quick validation checks ranges correctly", {
  # Load the synthetic data
  data_path <- "dashboard/data/synthetic_data_dirty.csv"
  if (!file.exists(data_path)) {
    data_path <- "../../dashboard/data/synthetic_data_dirty.csv"
  }
  
  skip_if_not(file.exists(data_path), "Synthetic data file not found")
  synthetic_data <- read.csv(data_path)
  
  # EQ-5D columns
  eq5d_cols <- c("mobility", "self_care", "usual_activities", "pain", "anxiety")
  for (col in eq5d_cols) {
    if (col %in% colnames(synthetic_data)) {
      range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
      # We expect some violations in the dirty data
      # but let's at least check that range is not totally crazy
      expect_gte(range_vals[1], 1)
      expect_lte(range_vals[2], 6) # 6 is the injected error
    }
  }
  
  # PHQ-9 columns
  phq9_cols <- paste0("phq", 1:9)
  for (col in phq9_cols) {
    if (col %in% colnames(synthetic_data)) {
      range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
      expect_gte(range_vals[1], 0)
      expect_lte(range_vals[2], 3)
    }
  }
  
  # OKS columns
  oks_cols <- paste0("oks", 1:12)
  for (col in oks_cols) {
    if (col %in% colnames(synthetic_data)) {
      range_vals <- range(synthetic_data[[col]], na.rm = TRUE)
      expect_gte(range_vals[1], 0)
      expect_lte(range_vals[2], 4)
    }
  }
})

