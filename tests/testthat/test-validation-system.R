# Comprehensive test of the PROMs validation system
library(dplyr)
library(yaml)

# Load our validation functions
# source removed
# source removed

cat("=== PROMs Validation System Test ===\n\n")

# Load the synthetic data
cat("📂 Loading synthetic data...\n")
# Try relative to root first, then relative to test file
data_path <- "dashboard/data/synthetic_data_dirty.csv"
if (!file.exists(data_path)) {
  data_path <- "../../dashboard/data/synthetic_data_dirty.csv"
}

if (file.exists(data_path)) {
  synthetic_data <- read.csv(data_path)
  cat("  ✅ Loaded", nrow(synthetic_data), "records\n")
  cat("  📋 Columns:", paste(colnames(synthetic_data), collapse = ", "), "\n\n")
} else {
  stop("❌ Synthetic data file not found at:", data_path)
}

# Test each instrument separately
instruments <- list(
  eq5d = list(
    name = "EQ-5D-5L",
    cols = c("mobility", "self_care", "usual_activities", "pain", "anxiety", "vas"),
    rules_file = "inst/rules/eq5d_rules.yml"
  ),
  phq9 = list(
    name = "PHQ-9",
    cols = paste0("phq", 1:9),
    rules_file = "inst/rules/phq9_rules.yml"
  ),
  oks = list(
    name = "Oxford Knee Score",
    cols = paste0("oks", 1:12),
    rules_file = "inst/rules/oks_rules.yml"
  )
)

results <- list()

for (instrument_name in names(instruments)) {
  instrument_info <- instruments[[instrument_name]]
  cat(paste0("🔍 Testing ", instrument_name, " validation...\n"))
  
  # Check if required columns exist
  missing_cols <- setdiff(instrument_info$cols, colnames(synthetic_data))
  if (length(missing_cols) > 0) {
    cat("  ❌ Missing columns:", paste(missing_cols, collapse = ", "), "\n")
    next
  }
  
  # Load rules for this instrument
  tryCatch({
    rules <- load_rules(system.file("rules", package = "PROMsValidator"), instruments = instrument_info$name)
    cat("  ✅ Loaded", nrow(rules), "rules\n")
    
    # Use the rules dataframe directly for validation
    rule_data <- rules
    
    cat("  📊", nrow(rule_data), "enabled rules to test\n")
    
    # Run validation
    validation_result <- validate_proms_data(
      data = synthetic_data,
      instruments = instrument_name,
      rule_repository = rule_data,
      return_type = "full"
    )
    
    # Store results
    results[[instrument_name]] <- validation_result
    
    # Display summary
    cat("  📈 Validation Results:\n")
    cat("    - Total records:", validation_result$summary$total_records, "\n")
    cat("    - Records with violations:", validation_result$summary$records_with_violations, "\n")
    cat("    - Total violations:", validation_result$summary$total_violations, "\n")
    cat("    - Critical violations:", validation_result$summary$critical_violations, "\n")
    cat("    - Warning violations:", validation_result$summary$warning_violations, "\n")
    cat("    - Violation rate:", round(validation_result$summary$violation_rate * 100, 2), "%\n")
    
    # Show top violations
    if (nrow(validation_result$detailed_violations) > 0) {
      cat("  🔍 Top 5 violations:\n")
      top_violations <- validation_result$detailed_violations %>%
        count(rule_id, rule_name, message, sort = TRUE) %>%
        head(5)
      
      for (i in seq_len(min(5, nrow(top_violations)))) {
        cat("    ", i, ". ", top_violations$rule_id[i], " (", top_violations$n[i], " records): ", 
            top_violations$message[i], "\n", sep = "")
      }
    } else {
      cat("  ✅ No violations found!\n")
    }
    
    cat("\n")
    
  }, error = function(e) {
    cat("  ❌ Error testing", instrument_name, ":", e$message, "\n\n")
  })
}

# Overall summary
cat("=== Overall Validation Summary ===\n")
total_records <- nrow(synthetic_data)
total_violations <- sum(sapply(results, function(r) r$summary$total_violations))
total_critical <- sum(sapply(results, function(r) r$summary$critical_violations))
total_warnings <- sum(sapply(results, function(r) r$summary$warning_violations))

cat("📊 Total records processed:", total_records, "\n")
cat("🚨 Total violations:", total_violations, "\n")
cat("⚠️  Critical violations:", total_critical, "\n")
cat("⚠️  Warning violations:", total_warnings, "\n")
cat("📈 Overall violation rate:", round((total_violations / total_records) * 100, 2), "%\n\n")

cat("🎉 Validation system test complete!\n")

# Helper function for null coalescing
`%||%` <- function(x, y) if (is.null(x) || is.na(x)) y else x
