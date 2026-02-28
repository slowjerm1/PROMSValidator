# generate_figure_4_13.R
# Generates scalability plot (Figure 4.13) from performance test results

library(ggplot2)

# Define dataset sizes (must match those used in test_performance.R)
sizes <- c(1000, 5000, 10000, 25000, 50000)

# Load saved performance results
results <- readRDS("dashboard/data/performance_results.rds")

# Ensure results are in the same order as sizes (just in case)
results <- results[match(sizes, results$size), ]

# Create the plot
p <- ggplot(results, aes(x = size, y = mean_ms)) +
  geom_point(size = 3, color = "steelblue") +
  geom_line(color = "steelblue") +
  scale_x_log10(breaks = sizes, labels = c("1K", "5K", "10K", "25K", "50K")) +
  scale_y_log10(breaks = c(10, 50, 100, 200, 500), limits = c(5, 600)) +
  annotation_logticks(sides = "bl") +
  labs(title = "Validation Engine Performance",
       subtitle = "Log‑log scale",
       x = "Number of Records",
       y = "Mean Latency (ms)") +
  theme_minimal(base_size = 12) +
  annotate("text", x = 2000, y = 400,
           label = paste0("Target: <100ms for 1K records\nAchieved: ",
                          round(results$mean_ms[results$size == 1000], 0), "ms"),
           hjust = 0, size = 4, color = "blue") +
  annotate("text", x = 30000, y = 500,
           label = "Scaling factor: ~10x latency for 50x data size",
           hjust = 0, size = 4, color = "darkgreen") +
  geom_text(aes(label = paste0(round(mean_ms), "ms")),
            vjust = -1, size = 3.5, color = "gray30")

# Create figures directory if it doesn't exist
if (!dir.exists("figures")) dir.create("figures")

# Save as PNG
ggsave("figures/figure_4_13_scalability.png", p, width = 8, height = 5, dpi = 300)

# Also display in R
print(p)

cat("Figure saved to figures/figure_4_13_scalability.png\n")
