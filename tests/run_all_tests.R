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
test_results <- test_dir("tests/testthat")

# Display summary
cat("\n=== Test Summary ===\n")
if (test_results$failed == 0 && test_results$error == 0) {
  cat("🎉 All tests passed!\n")
  cat("✅", test_results$passed, "tests passed\n")
} else {
  cat("❌ Some tests failed\n")
  cat("✅", test_results$passed, "tests passed\n")
  cat("❌", test_results$failed, "tests failed\n")
  cat("💥", test_results$error, "tests had errors\n")
  cat("⚠️ ", test_results$skipped, "tests skipped\n")
  cat("🕐", test_results$warning, "tests had warnings\n")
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
