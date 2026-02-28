library(PROMsValidator)
library(dplyr)

dirty <- readRDS("dashboard/data/synthetic_data_dirty.rds")
ground <- readRDS("dashboard/data/ground_truth.rds")

res <- validate_proms_data(dirty)

detected_rows <- res$detailed_violations %>%
  distinct(record_id) %>%
  left_join(dirty %>% mutate(row_id = row_number()) %>% select(record_id, row_id), by = "record_id") %>%
  pull(row_id)

true_positive_rows <- ground$row

tp <- length(intersect(detected_rows, true_positive_rows))
fp <- length(setdiff(detected_rows, true_positive_rows))
fn <- length(setdiff(true_positive_rows, detected_rows))

precision <- tp / (tp + fp)
recall <- tp / (tp + fn)
f1 <- 2 * precision * recall / (precision + recall)

cat("Precision:", round(precision, 4), "\nRecall:", round(recall, 4), "\nF1:", round(f1, 4), "\n")
