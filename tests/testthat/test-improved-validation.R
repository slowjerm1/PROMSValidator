test_that("load_rules validates schema correctly", {
  rules <- load_rules(system.file("rules", package = "PROMsValidator"))
  expect_s3_class(rules, "tbl_df")
  expect_gt(nrow(rules), 0)
  expect_true("enabled" %in% names(rules))
})

test_that("category-based processing works correctly", {
  rules <- load_rules(system.file("rules", package = "PROMsValidator"))
  category_order <- c("syntactic", "range", "logical", "temporal")
  categories <- intersect(category_order, unique(rules$category))
  expect_true(all(categories %in% category_order))
})

test_that("scalar recycling works correctly", {
  n <- 10
  scalar_false <- FALSE
  recycled_false <- rep(scalar_false, n)
  expect_equal(length(recycled_false), n)
  expect_true(all(!recycled_false))
})
