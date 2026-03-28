# Comprehensive test of the PROMs validation system
library(dplyr)
library(yaml)

test_that("full validation system works correctly", {
  # Load the synthetic data
  data_path <- "dashboard/data/synthetic_data_dirty.csv"
  if (!file.exists(data_path)) {
    data_path <- "../../dashboard/data/synthetic_data_dirty.csv"
  }
  
  skip_if_not(file.exists(data_path), "Synthetic data file not found")
  
  synthetic_data <- read.csv(data_path)
  
  # Test each instrument separately
  instruments <- list(
    eq5d = list(
      name = "EQ-5D-5L",
      cols = c("mobility", "self_care", "usual_activities", "pain", "anxiety", "vas")
    ),
    phq9 = list(
      name = "PHQ-9",
      cols = paste0("phq", 1:9)
    ),
    oks = list(
      name = "Oxford Knee Score",
      cols = paste0("oks", 1:12)
    )
  )
  
  for (instrument_name in names(instruments)) {
    instrument_info <- instruments[[instrument_name]]
    
    # Check if required columns exist
    missing_cols <- setdiff(instrument_info$cols, colnames(synthetic_data))
    expect_length(missing_cols, 0)
    
    # Load rules for this instrument
    rules <- load_rules(system.file("rules", package = "PROMsValidator"), instruments = instrument_info$name)
    expect_gt(nrow(rules), 0)
    
    # Run validation
    validation_result <- validate_proms_data(
      data = synthetic_data,
      instruments = instrument_info$name,
      rule_repository = rules,
      return_type = "full"
    )
    
    # Basic summary expectations
    expect_equal(validation_result$summary$total_records, nrow(synthetic_data))
    expect_type(validation_result$summary$violation_rate, "double")
    expect_s3_class(validation_result$detailed_violations, "data.frame")
  }
})
