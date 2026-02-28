# Test script to verify rule loading works
library(yaml)
library(dplyr)

# Test the new load_rules function
source("R/load_complex_rules.R")

# Test loading each instrument
instruments <- c("eq5d", "phq9", "oks")

for (instrument in instruments) {
  cat("Testing", instrument, "rule loading...\n")
  
  tryCatch({
    rules <- load_rules("inst/rules", instruments = instrument)
    cat("  Successfully loaded", instrument, "rules\n")
    cat("  Found", nrow(rules), "validation rules\n")
    cat("  Categories:", paste(unique(rules$category), collapse = ", "), "\n")
    cat("\n")
  }, error = function(e) {
    cat("  Failed to load", instrument, "rules:", e$message, "\n\n")
  })
}
