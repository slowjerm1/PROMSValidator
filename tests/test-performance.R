# =============================================================================
# Test Accuracy of PROMsValidator
# Compares detected violations against ground truth injected errors.
# Computes overall and per‑type precision, recall, F1.
# =============================================================================

library(PROMsValidator)
library(dplyr)

# -----------------------------------------------------------------------------
# 1. Load data
# -----------------------------------------------------------------------------
dirty <- readRDS("../dashboard/data/synthetic_data_dirty.rds")
ground <- readRDS("../dashboard/data/ground_truth.rds")

# Ensure ground has a type column (should already exist)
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
res <- validate_proms_data(dirty)

# -----------------------------------------------------------------------------
# 3. Get row numbers of detected records
# -----------------------------------------------------------------------------
# Add row numbers to dirty data for joining
dirty_with_row <- dirty %>%
  mutate(row_id = row_number())

detected_rows <- res$detailed_violations %>%
  distinct(record_id) %>%
  left_join(dirty_with_row %>% select(record_id, row_id), by = "record_id") %>%
  pull(row_id)

# Ground truth rows (all rows with injected errors)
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
# 5. Per‑type metrics
# -----------------------------------------------------------------------------
# Enrich detailed violations with row numbers and ground truth type
detailed_with_row <- res$detailed_violations %>%
  left_join(dirty_with_row %>% select(record_id, row_id), by = "record_id") %>%
  left_join(ground %>% select(row, record_id, type), by = c("row_id" = "row"))

# For each error type, compute TP, FP, FN
error_types <- unique(ground$type)
cat("========== PER‑TYPE ACCURACY ==========\n")

for (err_type in error_types) {
  # True positive rows for this type: rows that have this type in ground truth
  true_rows_type <- ground %>% filter(type == err_type) %>% pull(row)
  
  # Detected rows that have this type (i.e., at least one violation of this type was detected)
  detected_rows_type <- detailed_with_row %>%
    filter(type == err_type) %>%
    pull(row_id) %>%
    unique()
  
  # False positives: detected rows that do NOT have this type in ground truth
  fp_rows_type <- setdiff(detected_rows_type, true_rows_type)
  # False negatives: ground truth rows of this type that were not detected at all
  fn_rows_type <- setdiff(true_rows_type, detected_rows)
  
  tp_type <- length(intersect(detected_rows_type, true_rows_type))
  fp_type <- length(fp_rows_type)
  fn_type <- length(fn_rows_type)
  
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