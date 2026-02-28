test_that("load_rules returns a tibble", {
  rules <- load_rules(system.file("rules", package = "PROMsValidator"))
  expect_s3_class(rules, "tbl_df")
  expect_true(nrow(rules) > 0)
})
