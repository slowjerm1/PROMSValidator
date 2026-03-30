library(PROMsValidator)
library(dplyr)

dirty <- readRDS('../dashboard/data/synthetic_data_dirty.rds')
ground <- readRDS('../dashboard/data/ground_truth.rds')

# Check a few specific values
cat('Sample of OKS values:\n')
print(dirty[1:5, paste0('oks', 1:5)])

cat('\nSample of PHQ-9 values:\n')
print(dirty[1:5, paste0('phq', 1:5)])

cat('\nSample of EQ-5D values:\n')
print(dirty[1:5, c('mobility', 'self_care', 'usual_activities', 'pain', 'anxiety')])

# Check if any values are out of range
cat('\nOut of range OKS values:\n')
for (i in 1:12) {
  col <- paste0('oks', i)
  out_of_range <- dirty[!dirty[[col]] %in% 0:4, col]
  if (length(out_of_range) > 0) {
    cat(col, ':', unique(out_of_range), '\n')
  }
}

cat('\nOut of range PHQ-9 values:\n')
for (i in 1:9) {
  col <- paste0('phq', i)
  out_of_range <- dirty[!dirty[[col]] %in% 0:3, col]
  if (length(out_of_range) > 0) {
    cat(col, ':', unique(out_of_range), '\n')
  }
}

cat('\nOut of range EQ-5D values:\n')
for (col in c('mobility', 'self_care', 'usual_activities', 'pain', 'anxiety')) {
  out_of_range <- dirty[!dirty[[col]] %in% 1:5, col]
  if (length(out_of_range) > 0) {
    cat(col, ':', unique(out_of_range), '\n')
  }
}
