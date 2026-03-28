library(PROMsValidator)
library(dplyr)

# Load the clean data
clean_data <- readRDS("dashboard/data/synthetic_data_clean.rds")
rules <- load_rules(system.file("rules", package = "PROMsValidator"))

# Run validation
res <- validate_proms_data(clean_data, rule_repository = rules)

cat("Total Records:", nrow(clean_data), "\n")
cat("Records with Violations:", res$summary$violations, "\n")
cat("Violation Rate:", res$summary$violation_rate, "\n")

if (nrow(res$detailed_violations) > 0) {
  cat("\nTop 10 Triggered Rules:\n")
  rule_counts <- res$detailed_violations %>%
    group_by(rule_id, message) %>%
    summarise(count = n(), .groups = "drop") %>%
    arrange(desc(count))
  print(head(rule_counts, 10))
  
  # Look at the first violation details
  cat("\nExample Violation Details:\n")
  print(head(res$detailed_violations, 5))
}
