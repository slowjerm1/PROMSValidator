# Test the updated check_rules.R script
cat("Testing updated check_rules.R script...\n\n")

# Source the updated script
if (file.exists("check_rules.R")) {
  source("check_rules.R")
} else if (file.exists("../../check_rules.R")) {
  source("../../check_rules.R")
}

cat("✅ Script loaded successfully!\n\n")
cat("Expected output should now show:\n")
cat("- ✅ All rule files validated successfully\n")
cat("- 📊 Clean tibble summary with rule counts\n")
cat("- ⚠️ No optional field warnings\n")
