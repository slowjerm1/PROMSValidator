# Test script to verify rule loading works
library(yaml)
library(dplyr)

test_that("load_rules works for each instrument", {
  # Test loading each instrument
  instruments <- c("EQ-5D-5L", "PHQ-9", "Oxford Knee Score")
  
  for (instrument in instruments) {
    rules <- load_rules(system.file("rules", package = "PROMsValidator"), instruments = instrument)
    expect_gt(nrow(rules), 0)
    expect_true(all(rules$instrument == instrument))
    expect_type(rules$validation_logic, "character")
  }
})

