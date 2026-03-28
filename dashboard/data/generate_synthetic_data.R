# Generate 50,000 synthetic patients with EQ-5D-5L, PHQ-9, Oxford Knee Score
# Expanded with Demographics, Provider, and Surgical metadata
library(dplyr)
library(truncnorm)
set.seed(2026)

n <- 50000

# 1. Demographics and Surgical Identifiers
df_meta <- data.frame(
  patient_id = sprintf("PAT%06d", 1:n),
  record_id = sprintf("REC%09d", 1:n),
  provider = sample(c("Hospital Alpha", "Hospital Beta", "Hospital Gamma", "Hospital Delta", "Hospital Epsilon"), n, replace = TRUE, prob = c(0.3, 0.25, 0.2, 0.15, 0.1)),
  specialty = sample(c("Orthopaedics", "Mental Health", "General Medicine", "Urology"), n, replace = TRUE),
  region = sample(c("North", "South", "East", "West", "London"), n, replace = TRUE),
  age = round(rnorm(n, 65, 12)),
  gender = sample(c("Male", "Female", "Other"), n, replace = TRUE, prob = c(0.48, 0.50, 0.02)),
  ethnicity = sample(c("White", "Black", "Asian", "Mixed", "Other"), n, replace = TRUE, prob = c(0.8, 0.05, 0.08, 0.04, 0.03)),
  survey_mode = sample(c("Electronic", "Paper", "Telephone"), n, replace = TRUE, prob = c(0.7, 0.2, 0.1)),
  device_used = sample(c("Tablet", "Smartphone", "Desktop", "None"), n, replace = TRUE, prob = c(0.4, 0.3, 0.1, 0.2)),
  time_to_complete = round(rnorm(n, 12, 4)),
  comorbidity_count = sample(0:5, n, replace = TRUE, prob = c(0.4, 0.3, 0.15, 0.1, 0.03, 0.02)),
  baseline_severity = sample(c("Low", "Moderate", "High"), n, replace = TRUE),
  admission_type = sample(c("Elective", "Emergency", "Transfer"), n, replace = TRUE, prob = c(0.85, 0.1, 0.05)),
  surgeon_experience = sample(c("Junior", "Intermediate", "Senior", "Expert"), n, replace = TRUE),
  post_op_complications = sample(c("None", "Minor", "Major"), n, replace = TRUE, prob = c(0.9, 0.08, 0.02)),
  length_of_stay = round(rlnorm(n, meanlog = 1.5, sdlog = 0.5)),
  discharge_destination = sample(c("Home", "Rehab", "Other Hospital"), n, replace = TRUE, prob = c(0.8, 0.15, 0.05)),
  surgery_success = sample(c("Excellent", "Good", "Fair", "Poor"), n, replace = TRUE, prob = c(0.6, 0.3, 0.07, 0.03)),
  patient_satisfaction = round(rnorm(n, 85, 10))
)
df_meta$patient_satisfaction <- pmin(pmax(df_meta$patient_satisfaction, 0), 100)
df_meta$time_to_complete <- pmax(df_meta$time_to_complete, 2)
df_meta$length_of_stay <- pmax(df_meta$length_of_stay, 1)
df_meta$age <- pmin(pmax(df_meta$age, 18), 99)

# 2. Temporal Data (Dates)
df_dates <- data.frame(
  date_pre = as.Date("2025-01-01") + sample(0:100, n, replace = TRUE)
)
df_dates$surgery_date <- df_dates$date_pre + sample(7:30, n, replace = TRUE)
df_dates$discharge_date <- df_dates$surgery_date + df_meta$length_of_stay
df_dates$date_post <- df_dates$discharge_date + sample(180:230, n, replace = TRUE)

# 3. EQ-5D-5L Data Generation
latent_health_pre <- rnorm(n, mean = 0, sd = 1)
df_eq5d <- data.frame(
  mobility   = findInterval(latent_health_pre + rnorm(n, 0, 0.4), vec = c(-1.5, -0.5, 0.5, 1.5)) + 1,
  self_care  = findInterval(latent_health_pre + rnorm(n, 0, 0.4), vec = c(-1.5, -0.5, 0.5, 1.5)) + 1,
  usual_activities = findInterval(latent_health_pre + rnorm(n, 0, 0.4), vec = c(-1.5, -0.5, 0.5, 1.5)) + 1,
  pain       = findInterval(latent_health_pre + rnorm(n, 0, 0.4), vec = c(-1.5, -0.5, 0.5, 1.5)) + 1,
  anxiety    = findInterval(latent_health_pre + rnorm(n, 0, 0.4), vec = c(-1.5, -0.5, 0.5, 1.5)) + 1,
  vas        = round(100 * pnorm(-(latent_health_pre + rnorm(n, 0, 0.4))/1.5))
)

# EQ-5D Logical Fixes
df_eq5d$usual_activities <- ifelse(df_eq5d$mobility == 5, pmax(df_eq5d$usual_activities, 2), df_eq5d$usual_activities)
df_eq5d$usual_activities <- ifelse(df_eq5d$self_care == 5, pmax(df_eq5d$usual_activities, 2), df_eq5d$usual_activities)
df_eq5d$anxiety <- ifelse(df_eq5d$pain == 5, pmax(df_eq5d$anxiety, 2), df_eq5d$anxiety)
df_eq5d$pain <- ifelse(df_eq5d$mobility == 1, pmin(df_eq5d$pain, 4), df_eq5d$pain)
df_eq5d$self_care <- ifelse(df_eq5d$mobility < df_eq5d$self_care, df_eq5d$mobility, df_eq5d$self_care)
all_ones <- df_eq5d$mobility == 1 & df_eq5d$self_care == 1 & df_eq5d$usual_activities == 1 & df_eq5d$pain == 1 & df_eq5d$anxiety == 1
df_eq5d$vas[all_ones] <- 100
all_fives <- df_eq5d$mobility == 5 & df_eq5d$self_care == 5 & df_eq5d$usual_activities == 5 & df_eq5d$pain == 5 & df_eq5d$anxiety == 5
df_eq5d$vas[all_fives] <- 0
df_eq5d$vas <- ifelse(df_eq5d$vas == 100 & (df_eq5d$mobility > 2 | df_eq5d$self_care > 2), 95, df_eq5d$vas)
df_eq5d$vas <- ifelse(df_eq5d$mobility == 5 & df_eq5d$vas > 50, 45, df_eq5d$vas)

# 4. PHQ-9 Data Generation
latent_dep_pre <- rnorm(n, mean = 1.0, sd = 0.5)
phq_items_pre <- matrix(0, nrow = n, ncol = 9)
for (i in 1:9) phq_items_pre[, i] <- findInterval(latent_dep_pre + rnorm(n, 0, 0.2), vec = c(-0.5, 0.5, 1.5))
colnames(phq_items_pre) <- paste0("phq", 1:9)
df_phq9 <- as.data.frame(phq_items_pre)

# PHQ-9 Logical Fixes
idx <- abs( rowSums(df_phq9[,c('phq3','phq4','phq5')]) - rowSums(df_phq9[,c('phq6','phq7')]) ) > 3
df_phq9$phq6[idx] <- df_phq9$phq3[idx]; df_phq9$phq7[idx] <- df_phq9$phq4[idx]
total_temp <- rowSums(df_phq9[, 1:9])
idx <- total_temp >= 15 & (df_phq9$phq1 <= 1 | df_phq9$phq2 <= 1)
df_phq9$phq1[idx] <- 2; df_phq9$phq2[idx] <- 2
total_temp <- rowSums(df_phq9[, 1:9])
idx <- df_phq9$phq9 >= 2 & total_temp <= 14
df_phq9$phq9[idx] <- 1

# PHQ-9 Post-treatment
latent_dep_post <- latent_dep_pre - 1.5
phq_items_post <- matrix(0, nrow = n, ncol = 9)
for (i in 1:9) phq_items_post[, i] <- findInterval(latent_dep_post + rnorm(n, 0, 0.2), vec = c(-0.5, 0.5, 1.5))
colnames(phq_items_post) <- paste0("phq", 1:9, "_post")
df_phq9 <- cbind(df_phq9, phq_items_post)

# PHQ-9 Totals
df_phq9$phq_total_pre <- rowSums(df_phq9[, paste0("phq", 1:9)])
df_phq9$phq_total_post <- rowSums(df_phq9[, paste0("phq", 1:9, "_post")])
idx <- df_phq9$phq_total_pre >= 10 & (df_phq9$phq_total_pre - df_phq9$phq_total_post) < 6
df_phq9$phq_total_post[idx] <- pmax(0, df_phq9$phq_total_pre[idx] - 6)
df_phq9$phq_severity_pre <- as.character(cut(df_phq9$phq_total_pre, breaks = c(-Inf, 4, 9, 14, 19, Inf), labels = c("minimal", "mild", "moderate", "moderately severe", "severe")))

# 5. OKS Data Generation
latent_knee_pre <- rnorm(n, mean = 1.0, sd = 0.5)
oks_items_pre <- matrix(0, nrow = n, ncol = 12)
for (i in 1:12) oks_items_pre[, i] <- 4 - findInterval(latent_knee_pre + rnorm(n, 0, 0.2), vec = c(-1.5, -0.5, 0.5, 1.5))
colnames(oks_items_pre) <- paste0("oks", 1:12)
df_oks <- as.data.frame(oks_items_pre)

# OKS Post-treatment
latent_knee_post <- latent_knee_pre - 2.0
oks_items_post <- matrix(0, nrow = n, ncol = 12)
for (i in 1:12) oks_items_post[, i] <- 4 - findInterval(latent_knee_post + rnorm(n, 0, 0.2), vec = c(-1.5, -0.5, 0.5, 1.5))
colnames(oks_items_post) <- paste0("oks", 1:12, "_post")
df_oks <- cbind(df_oks, oks_items_post)

# OKS Totals
df_oks$oks_total_pre <- rowSums(df_oks[, paste0("oks", 1:12)])
df_oks$oks_total_post <- rowSums(df_oks[, paste0("oks", 1:12, "_post")])
idx <- (df_oks$oks_total_post - df_oks$oks_total_pre) < 8
df_oks$oks_total_post[idx] <- df_oks$oks_total_pre[idx] + 8
pain_pre <- rowSums(df_oks[, c("oks1", "oks5", "oks8", "oks11")])
pain_post <- rowSums(df_oks[, c("oks1_post", "oks5_post", "oks8_post", "oks11_post")])
idx <- (pain_post - pain_pre) < 2
df_oks$oks1_post[idx] <- pmin(4, df_oks$oks1[idx] + 2)
df_oks$oks_total_post[idx] <- rowSums(df_oks[idx, paste0("oks", 1:12, "_post")])

# 6. Merge and Save
full_data <- cbind(df_meta, df_dates, df_eq5d, df_phq9, df_oks)

saveRDS(full_data, "dashboard/data/synthetic_data.rds")
write.csv(full_data, "dashboard/data/synthetic_data.csv", row.names = FALSE)
saveRDS(full_data, "dashboard/data/synthetic_data_clean.rds")
write.csv(full_data, "dashboard/data/synthetic_data_clean.csv", row.names = FALSE)

cat("✅ 50,000 Expanded synthetic patients generated with demographics and provider info.\n")
