library(microbenchmark)
library(PROMsValidator)

sizes <- c(1000, 5000, 10000, 25000, 50000)
results <- data.frame()

for (sz in sizes) {
  source("dashboard/data/generate_synthetic_data.R", local = TRUE)
  df <- head(readRDS("dashboard/data/synthetic_data.rds"), sz)
  tm <- microbenchmark(validate_proms_data(df), times = 10)
  results <- rbind(results, data.frame(
    size = sz,
    mean_ms = mean(tm$time) / 1e6,
    sd_ms = sd(tm$time) / 1e6
  ))
}
print(results)

# Optional plot
library(ggplot2)
ggplot(results, aes(x = size, y = mean_ms)) +
  geom_point() + geom_line() +
  labs(title = "Validation Latency", x = "Records", y = "Mean Time (ms)") +
  theme_minimal()
#
