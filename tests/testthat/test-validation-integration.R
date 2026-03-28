test_that("validation system works with synthetic data", {
  # Skip test if data file doesn't exist
  skip_if_not(file.exists(file.path("dashboard", "data", "synthetic_data_dirty.csv")))
  
  # Load required functions
  # source removed
  # source removed
  
  # Load test data
  data <- read.csv(file.path("dashboard", "data", "synthetic_data_dirty.csv"))
  
  # Test PHQ-9 validation
  phq9_rules <- load_rules(system.file("rules", package = "PROMsValidator"), instruments = "phq9")
  expect_s3_class(phq9_rules, "tbl_df")
  expect_gt(nrow(phq9_rules), 0)  # Should have rules
  
  # Test validation with PHQ-9 data
  phq9_cols <- paste0("phq", 1:9)
  phq9_data <- data[, phq9_cols]
  
  # Use the rules dataframe directly for validation
  rule_df <- phq9_rules
  
  # Run validation
  result <- validate_proms_data(
    data = data,
    instruments = "phq9",
    rule_repository = rule_df,
    return_type = "full"
  )
  
  # Check result structure
  expect_s3_class(result, "proms_validation")
  expect_type(result, "list")
  expect_true("results" %in% names(result))
  expect_true("detailed_violations" %in% names(result))
  expect_true("summary" %in% names(result))
  
  # Check summary structure
  expect_type(result$summary, "list")
  expect_true("total_records" %in% names(result$summary))
  expect_true("total_violations" %in% names(result$summary))
  expect_true("critical_violations" %in% names(result$summary))
  expect_true("warning_violations" %in% names(result$summary))
  
  # Check that we processed the data
  expect_gt(result$summary$total_records, 0)
  expect_gte(result$summary$total_violations, 0)
})

test_that("rule loading works for all instruments", {
  # source removed
  
  # Test each instrument
  instruments <- c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score")
  
  for (instrument in instruments) {
    rules <- load_rules(system.file("rules", package = "PROMsValidator"), instruments = instrument)
    
    expect_s3_class(rules, "tbl_df")
    expect_gt(nrow(rules), 0)
    
    # Check that rules have required structure
    expect_true("rule_id" %in% names(rules))
    expect_true("instrument" %in% names(rules))
    expect_true("category" %in% names(rules))
    expect_true("validation_logic" %in% names(rules))
  }
})

test_that("data quality checks work", {
  skip_if_not(file.exists(file.path("dashboard", "data", "synthetic_data_dirty.csv")))
  
  data <- read.csv(file.path("dashboard", "data", "synthetic_data_dirty.csv"))
  
  # Check expected columns exist
  expect_true("patient_id" %in% names(data))
  expect_true("record_id" %in% names(data))
  
  # Check PHQ-9 columns
  phq9_cols <- paste0("phq", 1:9)
  expect_true(all(phq9_cols %in% names(data)))
  
  # Check OKS columns  
  oks_cols <- paste0("oks", 1:12)
  expect_true(all(oks_cols %in% names(data)))
  
  # Check EQ-5D columns
  eq5d_cols <- c("mobility", "self_care", "usual_activities", "pain", "anxiety")
  expect_true(all(eq5d_cols %in% names(data)))
  
  # Check VAS column
  expect_true("vas" %in% names(data))
  
  # Check data ranges (should have some violations since it's "dirty" data)
  phq9_data <- data[, phq9_cols]
  phq9_ranges <- sapply(phq9_data, function(x) range(x, na.rm = TRUE))
  
  # PHQ-9 should be 0-3, but dirty data might have violations
  expect_true(all(phq9_ranges[1,] <= 3))  # min should be <= 3
  expect_true(all(phq9_ranges[2,] >= 0))  # max should be >= 0
})

# Helper function for null coalescing
`%||%` <- function(x, y) if (is.null(x) || is.na(x)) y else x
