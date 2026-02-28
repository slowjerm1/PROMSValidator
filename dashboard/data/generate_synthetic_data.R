# Generate 12,500 synthetic patients with EQ-5D-5L, PHQ-9, Oxford Knee Score
library(dplyr)
set.seed(2026)

n <- 12500

# Helper
sample_with_prob <- function(n, values, probs) {
  sample(values, n, replace = TRUE, prob = probs)
}

# EQ-5D-5L
eq5d_probs <- list(
  mobility    = c(0.60, 0.20, 0.10, 0.07, 0.03),
  self_care   = c(0.70, 0.15, 0.08, 0.05, 0.02),
  usual_act   = c(0.50, 0.25, 0.12, 0.08, 0.05),
  pain        = c(0.30, 0.30, 0.20, 0.15, 0.05),
  anxiety     = c(0.40, 0.30, 0.15, 0.10, 0.05)
)

df_eq5d <- data.frame(
  patient_id = sprintf("PAT%06d", 1:n),
  record_id = sprintf("REC%09d", 1:n),
  mobility   = sample_with_prob(n, 1:5, eq5d_probs$mobility),
  self_care  = sample_with_prob(n, 1:5, eq5d_probs$self_care),
  usual_activities = sample_with_prob(n, 1:5, eq5d_probs$usual_act),
  pain       = sample_with_prob(n, 1:5, eq5d_probs$pain),
  anxiety    = sample_with_prob(n, 1:5, eq5d_probs$anxiety),
  vas        = round(runif(n, 0, 100))
)

# PHQ-9 (simplified)
library(truncnorm)
latent_depression <- rnorm(n, mean = 0, sd = 1)
phq_items <- matrix(0, nrow = n, ncol = 9)
for (i in 1:9) {
  phq_items[, i] <- findInterval(latent_depression + rnorm(n, 0, 0.5),
                                 vec = c(-0.5, 0.5, 1.5))
}
colnames(phq_items) <- paste0("phq", 1:9)
df_phq9 <- as.data.frame(phq_items)
df_phq9$patient_id <- df_eq5d$patient_id
df_phq9$record_id  <- df_eq5d$record_id
df_phq9 <- df_phq9[, c("patient_id", "record_id", paste0("phq", 1:9))]

# Oxford Knee Score
latent_knee <- rnorm(n, mean = 0, sd = 1)
oks_items <- matrix(0, nrow = n, ncol = 12)
for (i in 1:12) {
  oks_items[, i] <- 4 - findInterval(latent_knee + rnorm(n, 0, 0.5),
                                     vec = c(-1.5, -0.5, 0.5, 1.5))
}
colnames(oks_items) <- paste0("oks", 1:12)
df_oks <- as.data.frame(oks_items)
df_oks$patient_id <- df_eq5d$patient_id
df_oks$record_id  <- df_eq5d$record_id
df_oks <- df_oks[, c("patient_id", "record_id", paste0("oks", 1:12))]

# Merge
full_data <- df_eq5d %>%
  left_join(df_phq9, by = c("patient_id", "record_id")) %>%
  left_join(df_oks,   by = c("patient_id", "record_id"))

# Save
saveRDS(full_data, "dashboard/data/synthetic_data.rds")
write.csv(full_data, "dashboard/data/synthetic_data.csv", row.names = FALSE)
