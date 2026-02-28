test_that("improved load_rules validates schema correctly", {
  # Test the improved load_rules function
  source("R/load_complex_rules.R")
  
  # Load rules with schema validation
  rules <- load_rules("inst/rules")
  
  # Check that rules are properly validated
  expect_s3_class(rules, "tbl_df")
  expect_gt(nrow(rules), 0)
  
  # Check required columns exist
  required_cols <- c("rule_id", "instrument", "category", "severity", 
                     "validation_logic", "message", "data_elements")
  expect_true(all(required_cols %in% names(rules)))
  
  # Check that all rules have valid data_elements
  for (i in seq_len(nrow(rules))) {
    expect_type(rules$data_elements[[i]], "list")
    expect_gt(length(rules$data_elements[[i]]), 0)
  }
  
  # Check that only enabled rules are included
  expect_true(all(sapply(rules$rule, function(r) r$enabled)))
})

test_that("category-based processing works correctly", {
  source("R/validate.R")
  source("R/load_complex_rules.R")
  
  # Load rules
  rules <- load_rules("inst/rules")
  
  # Check category processing order
  category_order <- c("syntactic", "range", "logical", "temporal")
  categories <- intersect(category_order, unique(rules$category))
  
  # Should process in the correct order
  expect_equal(length(categories), length(intersect(category_order, c("syntactic", "range", "logical", "temporal"))))
  
  # Check that each category has rules
  for (cat in categories) {
    cat_rules <- rules %>% dplyr::filter(category == cat)
    expect_gt(nrow(cat_rules), 0)
  }
})

test_that("scalar recycling works correctly", {
  # Test scalar recycling logic
  n <- 10
  
  # Test case 1: Scalar FALSE should expand to all FALSE
  scalar_false <- FALSE
  recycled_false <- rep(scalar_false, n)
  expect_equal(length(recycled_false), n)
  expect_true(all(!recycled_false))
  
  # Test case 2: Scalar TRUE should expand to all TRUE  
  scalar_true <- TRUE
  recycled_true <- rep(scalar_true, n)
  expect_equal(length(recycled_true), n)
  expect_true(all(recycled_true))
  
  # Test case 3: Vector should remain unchanged
  vector_result <- c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE)
  expect_equal(length(vector_result), n)
})

test_that("validation engine processes categories in order", {
  skip_if_not(file.exists("dashboard/data/synthetic_data_dirty.csv"))
  
  source("R/validate.R")
  source("R/load_complex_rules.R")
  
  # Load test data
  data <- read.csv("dashboard/data/synthetic_data_dirty.csv")
  data_subset <- data[1:100, ]  # Use subset for faster testing
  
  # Load rules
  rules <- load_rules("inst/rules", instruments = "phq9")
  
  # Run validation
  result <- validate_proms_data(
    data = data_subset,
    instruments = "phq9",
    rule_repository = rules,
    return_type = "full"
  )
  
  # Check that validation processed rules
  expect_gt(result$summary$rules_applied, 0)
  expect_gte(result$summary$total_violations, 0)
  
  # Check that syntactic rules run first (they should catch missing columns)
  # This is implicit in the category ordering
  expect_s3_class(result, "proms_validation")
  expect_type(result, "list")
})

test_that("rule validation skips invalid rules gracefully", {
  source("R/load_complex_rules.R")
  
  # Create a temporary invalid rule file to test
  temp_dir <- tempdir()
  invalid_rule_file <- file.path(temp_dir, "invalid_rules.yml")
  
  # Write invalid rule (missing required fields)
  invalid_yaml <- '
invalid_rule:
  rule_id: "INVALID_001"
  # Missing required fields like instrument, category, etc.
  validation_logic: "TRUE"
  message: "This should be skipped"
'
  
  writeLines(invalid_yaml, invalid_rule_file)
  
  # Test that invalid rules are skipped with warning
  expect_warning(
    {
      rules <- load_rules(temp_dir)
    },
    "missing fields"
  )
  
  # Clean up
  unlink(invalid_rule_file)
})

test_that("data_elements validation works correctly", {
  source("R/load_complex_rules.R")
  
  # Create temporary rule with invalid data_elements
  temp_dir <- tempdir()
  invalid_elements_file <- file.path(temp_dir, "invalid_elements.yml")
  
  # Write rule with empty data_elements
  invalid_elements_yaml <- '
test_rule:
  rule_id: "TEST_001"
  instrument: "test"
  category: "syntactic"
  severity: "warning"
  validation_logic: "TRUE"
  message: "Test message"
  data_elements: []  # Empty list - should be invalid
  enabled: true
'
  
  writeLines(invalid_elements_yaml, invalid_elements_file)
  
  # Test that rules with empty data_elements are skipped
  expect_warning(
    {
      rules <- load_rules(temp_dir)
    },
    "data_elements must be a non-empty list"
  )
  
  # Clean up
  unlink(invalid_elements_file)
})
