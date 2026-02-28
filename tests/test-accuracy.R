# =============================================================================
# Test Accuracy of PROMsValidator – Corrected for ground truth with row numbers
# =============================================================================

library(PROMsValidator)
library(dplyr)

# -----------------------------------------------------------------------------
# 1. Load data
# -----------------------------------------------------------------------------
dirty <- readRDS("dashboard/data/synthetic_data_dirty.rds")
ground <- readRDS("dashboard/data/ground_truth.rds")

# Ensure ground has type column
if (!"type" %in% names(ground)) {
  ground <- ground %>%
    mutate(type = case_when(
      grepl("RAN", rule) ~ "out_of_range",
      grepl("LOG", rule) ~ "logical",
      grepl("TEM", rule) ~ "temporal",
      TRUE ~ "other"
    ))
}

# -----------------------------------------------------------------------------
# 2. Run validation
# -----------------------------------------------------------------------------
res <- validate_proms_data(dirty)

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
detailed_with_type <- res$detailed_violations %>%
  left_join(dirty_with_row %>% select(record_id, row_id), by = "record_id") %>%
  left_join(ground %>% select(row, rule, type), by = c("row_id" = "row"))

error_types <- unique(ground$type)
cat("========== PER‑TYPE ACCURACY ==========\n")

for (err_type in error_types) {
  true_rows_type <- ground %>% filter(type == err_type) %>% pull(row)
  
  detected_rows_type <- detailed_with_type %>%
    filter(type == err_type) %>%
    pull(row_id) %>%
    unique()
  
  tp_type <- length(intersect(detected_rows_type, true_rows_type))
  fp_type <- length(setdiff(detected_rows_type, true_rows_type))
  fn_type <- length(setdiff(true_rows_type, detected_rows))
  
  precision_type <- if (tp_type + fp_type > 0) tp_type / (tp_type + fp_type) else NA
  recall_type    <- if (tp_type + fn_type > 0) tp_type / (tp_type + fn_type) else NA
  f1_type        <- if (!is.na(precision_type) && !is.na(recall_type) && precision_type + recall_type > 0)
    2 * precision_type * recall_type / (precision_type + recall_type) else NA
  
  cat("\n---", err_type, "---\n")
  cat("Precision:", ifelse(is.na(precision_type), "N/A", round(precision_type, 4)), "\n")
  cat("Recall:   ", ifelse(is.na(recall_type),    "N/A", round(recall_type, 4)),    "\n")
  cat("F1-score: ", ifelse(is.na(f1_type),        "N/A", round(f1_type, 4)),        "\n")
}

cat("\n======================================\n")