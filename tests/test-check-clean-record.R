library(PROMsValidator)
library(dplyr)

dirty <- readRDS('../dashboard/data/synthetic_data_dirty.rds')
ground <- readRDS('../dashboard/data/ground_truth.rds')

# Find a record that should be clean (not in ground truth)
clean_rows <- setdiff(1:nrow(dirty), ground$row)
clean_row <- clean_rows[1]
clean_record <- dirty$record_id[clean_row]

cat('Checking clean record:', clean_record, 'row:', clean_row, '\n')

# Check its values
cat('\nEQ-5D values:\n')
print(dirty[clean_row, c('mobility', 'self_care', 'usual_activities', 'pain', 'anxiety')])

cat('\nPHQ-9 values:\n')
print(dirty[clean_row, paste0('phq', 1:9)])

cat('\nOKS values:\n')
print(dirty[clean_row, paste0('oks', 1:12)])

# Check if it actually has violations
res <- validate_proms_data(dirty[clean_row, ])
if (nrow(res$detailed_violations) > 0) {
  cat('\nViolations detected for this supposedly clean record:\n')
  print(res$detailed_violations)
} else {
  cat('\nNo violations - good!\n')
}
