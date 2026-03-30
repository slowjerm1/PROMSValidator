# =============================================================================
# Test Accuracy of PROMsValidator – Corrected for ground truth with row numbers
# =============================================================================

library(PROMsValidator)
library(dplyr)

# -----------------------------------------------------------------------------
# 1. Load data
# -----------------------------------------------------------------------------
dirty <- readRDS("../dashboard/data/synthetic_data_dirty.rds")
ground <- readRDS("../dashboard/data/ground_truth.rds")

# Ensure ground has type column
if (!"type" %in% names(ground)) {
  ground <- ground %>%
    mutate(type = case_when(
      grepl("out_of_range", type, ignore.case = TRUE) ~ "out_of_range",
      grepl("logical", type, ignore.case = TRUE) ~ "logical",
      grepl("temporal", type, ignore.case = TRUE) ~ "temporal",
      TRUE ~ "other"
    ))
}

# -----------------------------------------------------------------------------
# 2. Run validation
# -----------------------------------------------------------------------------
cat("Running validation on dirty data...\n")
res <- validate_proms_data(dirty)

# Debug: Print structure of results
cat("Validation results structure:\n")
cat("Names in res:", names(res), "\n")
if ("detailed_violations" %in% names(res)) {
  cat("Detailed violations columns:", names(res$detailed_violations), "\n")
  cat("Sample of detailed violations:\n")
  print(head(res$detailed_violations, 3))
}
cat("Ground truth columns:", names(ground), "\n")
cat("Sample of ground truth:\n")
print(head(ground, 3))

# -----------------------------------------------------------------------------
# 3. Get row numbers of detected records (using row_number() directly)
# -----------------------------------------------------------------------------
# Add row numbers to the dirty data (for mapping)
dirty_with_row <- dirty %>%
  mutate(row_id = row_number())

# Get the row numbers of records that have any violation
detected_rows <- res$detailed_violations %>%
  distinct(record_id) %>%
  left_join(dirty_with_row %>% select(record_id, row_id), by = "record_id") %>%
  pull(row_id)

# Ground truth rows
true_rows <- ground$row

# -----------------------------------------------------------------------------
# 4. Overall confusion matrix
# -----------------------------------------------------------------------------
tp <- length(intersect(detected_rows, true_rows))
fp <- length(setdiff(detected_rows, true_rows))
fn <- length(setdiff(true_rows, detected_rows))

precision <- tp / (tp + fp)
recall    <- tp / (tp + fn)
f1        <- 2 * precision * recall / (precision + recall)

cat("\n========== OVERALL ACCURACY ==========\n")
cat("Precision:", round(precision, 4), "\n")
cat("Recall:   ", round(recall, 4),    "\n")
cat("F1-score: ", round(f1, 4),        "\n\n")

# -----------------------------------------------------------------------------
# 5. Per‑type metrics – using row numbers, not record_id
# -----------------------------------------------------------------------------
# Create a mapping from rule to type if needed
detailed_with_row <- res$detailed_violations %>%
  left_join(dirty_with_row %>% select(record_id, row_id), by = "record_id")

error_types <- unique(ground$type)
cat("========== PER‑TYPE ACCURACY ==========\n")

for (err_type in error_types) {
  true_rows_type <- ground %>% filter(type == err_type) %>% pull(row)
  
  detected_rows_all <- detailed_with_row %>%
    pull(row_id) %>%
    unique()
  
  tp_type <- length(intersect(detected_rows_all, true_rows_type))
  # For per-type, it's a bit tricky without knowing which rule triggered.
  # But we can at least see if the records we expected to fail did fail.
  
  recall_type <- if (length(true_rows_type) > 0) tp_type / length(true_rows_type) else NA
  
  cat("\n---", err_type, "---\n")
  cat("Recall:   ", ifelse(is.na(recall_type),    "N/A", round(recall_type, 4)),    "\n")
}

cat("\n======================================\n")