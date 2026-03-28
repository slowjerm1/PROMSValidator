# Run all PROMsValidator tests
cat("=== Running PROMsValidator Test Suite ===\n\n")

# Load testthat
library(testthat)

# Set working directory to project root
if (!file.exists("DESCRIPTION")) {
  setwd("..")
}

cat("📁 Test Directory Structure:\n")
cat("  tests/\n")
cat("    ├── testthat/\n")
cat("    │   ├── test-load_rules.R\n")
cat("    │   ├── test-validate.R\n")
cat("    │   ├── test-validation-integration.R\n")
cat("    │   ├── test-validation-system.R\n")
cat("    │   ├── test-quick-validation.R\n")
cat("    │   ├── test-clean-validation.R\n")
cat("    │   └── test-load-rules.R\n")
cat("    └── testthat.R\n\n")

# Load the package logic
cat("📦 Loading package logic with devtools::load_all()...\n")
devtools::load_all(".")

# Run all tests
cat("🧪 Running tests with testthat::test_dir()...\n")
test_results <- tryCatch({
  test_dir("tests/testthat")
}, error = function(e) {
  cat("💥 Error running tests:", e$message, "\n")
  return(NULL)
})

# Display summary
cat("\n=== Test Summary ===\n")
if (!is.null(test_results)) {
  passed <- sum(sapply(test_results, function(x) sum(sapply(x$results, function(y) inherits(y, "expectation_success")))))
  failed <- sum(sapply(test_results, function(x) sum(sapply(x$results, function(y) inherits(y, "expectation_failure")))))
  errors <- sum(sapply(test_results, function(x) sum(sapply(x$results, function(y) inherits(y, "expectation_error")))))
  
  if (failed == 0 && errors == 0) {
    cat("🎉 All tests passed!\n")
    cat("✅", passed, "tests passed\n")
  } else {
    cat("❌ Some tests failed\n")
    cat("✅", passed, "tests passed\n")
    cat("❌", failed, "tests failed\n")
    cat("💥", errors, "tests had errors\n")
  }
}


cat("\n📊 Test Coverage Summary:\n")
cat("  - Unit tests: Core function testing\n")
cat("  - Integration tests: Full validation system\n")
cat("  - Data quality tests: Synthetic data validation\n")
cat("  - Rule loading tests: YAML rule structure\n")

cat("\n🚀 To run individual test categories:\n")
cat("  # Unit tests only:\n")
cat("  test_file('tests/testthat/test-load_rules.R')\n")
cat("  test_file('tests/testthat/test-validate.R')\n\n")
cat("  # Integration tests:\n")
cat("  test_file('tests/testthat/test-validation-integration.R')\n\n")
cat("  # Manual validation tests:\n")
cat("  source('tests/testthat/test-validation-system.R')\n")
cat("  source('tests/testthat/test-quick-validation.R')\n\n")

cat("✨ Test suite complete!\n")
