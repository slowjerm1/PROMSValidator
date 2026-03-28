# Inject controlled errors into synthetic data for validation testing
# Updated for 25k records and provider-level performance variations
library(dplyr)
set.seed(2026)

# Load clean data
data_clean <- readRDS("dashboard/data/synthetic_data_clean.rds")
n <- nrow(data_clean)

# We want Hospital Delta and Hospital Epsilon to have much higher error rates
# for benchmarking purposes.
data_dirty <- data_clean
ground_truth <- data.frame()

# Define error rates per provider
provider_rates <- list(
  "Hospital Alpha"   = 0.02,
  "Hospital Beta"    = 0.03,
  "Hospital Gamma"   = 0.04,
  "Hospital Delta"   = 0.12,
  "Hospital Epsilon" = 0.18
)

# Inject errors by provider
for (prov in names(provider_rates)) {
  prov_idx <- which(data_dirty$provider == prov)
  n_prov <- length(prov_idx)
  n_err <- floor(n_prov * provider_rates[[prov]])
  
  if (n_err > 0) {
    err_idx <- sample(prov_idx, n_err)
    
    # Divide errors into types
    # 40% out of range, 30% logical total, 20% logical consistency, 10% temporal
    types <- sample(c("out_of_range", "logical_total", "logical_consistency", "temporal"), 
                    n_err, replace = TRUE, prob = c(0.4, 0.3, 0.2, 0.1))
    
    for (i in 1:n_err) {
      idx <- err_idx[i]
      type <- types[i]
      
      if (type == "out_of_range") {
        # EQ5D mobility max is 5
        data_dirty$mobility[idx] <- 6
      } else if (type == "logical_total") {
        # PHQ-9 total mismatch
        data_dirty$phq_total_pre[idx] <- data_dirty$phq_total_pre[idx] + 10
      } else if (type == "logical_consistency") {
        # PHQ-9 severity mismatch
        data_dirty$phq_severity_pre[idx] <- "minimal"
        data_dirty$phq_total_pre[idx] <- 25
      } else if (type == "temporal") {
        # Date mismatch
        data_dirty$date_post[idx] <- data_dirty$date_pre[idx] - 30
      }
      
      ground_truth <- rbind(ground_truth, data.frame(
        row = idx, 
        record_id = data_dirty$record_id[idx],
        provider = prov,
        type = type
      ))
    }
  }
}

# Save dirty data
saveRDS(data_dirty, "dashboard/data/synthetic_data_dirty.rds")
write.csv(data_dirty, "dashboard/data/synthetic_data_dirty.csv", row.names = FALSE)

# Save ground truth for accuracy calculation
saveRDS(ground_truth, "dashboard/data/ground_truth.rds")
write.csv(ground_truth, "dashboard/data/ground_truth.csv", row.names = FALSE)

cat("✅ Errors injected into", nrow(ground_truth), "records with provider-level variations.\n")
cat("📊 Benchmarking baseline established.\n")
