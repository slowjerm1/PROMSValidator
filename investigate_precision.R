# Investigate why precision is so low by looking at triggered rules on clean data
library(PROMsValidator)
library(dplyr)

clean_data <- readRDS("dashboard/data/synthetic_data_clean.rds")
res <- validate_proms_data(clean_data)

if (nrow(res$detailed_violations) > 0) {
  cat("❌ Found", nrow(res$detailed_violations), "violations in CLEAN data!\n")
  
  # Group by rule to see which ones are the main offenders
  rule_summary <- res$detailed_violations %>%
    group_by(rule_id, rule_name, message) %>%
    summarise(count = n(), .groups = "drop") %>%
    arrange(desc(count))
  
  print(head(rule_summary, 20))
  
  # Let's look at one specific record that failed
  if (nrow(res$detailed_violations) > 0) {
    first_bad_record_id <- res$detailed_violations$record_id[1]
    first_bad_rule_id <- res$detailed_violations$rule_id[1]
    
    cat("\nExample record failing rule:", first_bad_rule_id, "\n")
    print(clean_data %>% filter(record_id == first_bad_record_id))
  }
} else {
  cat("✅ Clean data is truly clean!\n")
}
