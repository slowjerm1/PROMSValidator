library(dplyr)
set.seed(2026)

data_clean <- readRDS("dashboard/data/synthetic_data.rds")
n <- nrow(data_clean)

error_types <- c("out_of_range", "logical", "temporal")
rates <- c(0.05, 0.03, 0.02)

data_dirty <- data_clean
ground_truth <- data.frame()

for (i in seq_along(error_types)) {
  err_type <- error_types[i]
  rate <- rates[i]
  n_err <- floor(n * rate)
  rows <- sample(1:n, n_err, replace = FALSE)

  if (err_type == "out_of_range") {
    data_dirty$mobility[rows] <- 6          # invalid
    data_dirty$phq1[rows] <- 4              # invalid
    ground_truth <- rbind(ground_truth,
                          data.frame(row = rows, type = err_type))
  } else if (err_type == "logical") {
    data_dirty$mobility[rows] <- 5
    data_dirty$self_care[rows] <- 1
    ground_truth <- rbind(ground_truth,
                          data.frame(row = rows, type = err_type))
  } else if (err_type == "temporal") {
    # No date column; just record for now
    ground_truth <- rbind(ground_truth,
                          data.frame(row = rows, type = err_type))
  }
}

saveRDS(data_dirty, "dashboard/data/synthetic_data_dirty.rds")
write.csv(data_dirty, "dashboard/data/synthetic_data_dirty.csv", row.names = FALSE)

saveRDS(ground_truth, "dashboard/data/ground_truth.rds")
write.csv(ground_truth, "dashboard/data/ground_truth.csv", row.names = FALSE)
