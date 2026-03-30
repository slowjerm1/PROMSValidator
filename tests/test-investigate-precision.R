library(PROMsValidator)
library(dplyr)

dirty <- readRDS('../dashboard/data/synthetic_data_dirty.rds')
ground <- readRDS('../dashboard/data/ground_truth.rds')
res <- validate_proms_data(dirty)

# Check how many violations per record
violations_per_record <- res$detailed_violations %>%
  group_by(record_id) %>%
  summarise(n_violations = n()) %>%
  arrange(desc(n_violations))

cat('Top 10 records with most violations:\n')
print(head(violations_per_record, 10))

cat('\nDistribution of violations per record:\n')
print(table(violations_per_record$n_violations))

# Check specific record with multiple violations
if (nrow(violations_per_record) > 0) {
  worst_record <- violations_per_record$record_id[1]
  cat('\nViolations for record', worst_record, ':\n')
  print(res$detailed_violations %>% filter(record_id == worst_record))
  
  # Check if this record is in ground truth
  cat('\nIs this record in ground truth?\n')
  dirty_with_row <- dirty %>% mutate(row_id = row_number())
  row_of_worst <- dirty_with_row %>% filter(record_id == worst_record) %>% pull(row_id)
  cat('Row number:', row_of_worst, '\n')
  print(ground %>% filter(row == row_of_worst))
}

# Overall stats
cat('\nTotal records with violations:', nrow(violations_per_record), '\n')
cat('Total injected errors:', nrow(ground), '\n')
cat('Total violations detected:', nrow(res$detailed_violations), '\n')
