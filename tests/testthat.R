library(testthat)
library(PROMsValidator)

# Run automated tests
test_check("PROMsValidator")

# Also run manual validation tests for development
if (interactive()) {
  cat("\n🧪 Running manual validation tests...\n")
  
  # Source manual test files
  manual_tests <- list(
    "test-validation-system.R" = "Comprehensive validation system test",
    "test-quick-validation.R" = "Quick data quality check",
    "test-clean-validation.R" = "Clean validation test"
  )
  
  for (test_file in names(manual_tests)) {
    test_path <- file.path("testthat", test_file)
    if (file.exists(test_path)) {
      cat(sprintf("  📋 Running %s...\n", manual_tests[[test_file]]))
      tryCatch({
        source(test_path)
      }, error = function(e) {
        cat(sprintf("    ❌ Error in %s: %s\n", test_file, e$message))
      })
    }
  }
  
  cat("✅ Manual tests complete!\n")
}
