test_that("validate catches out-of-range values", {
  df <- data.frame(
    patient_id = "P1",
    record_id = "R1",
    mobility = 6,
    self_care = 1,
    usual_activities = 1,
    pain = 2,
    anxiety = 2,
    vas = 50
  )
  res <- validate_proms_data(df)
  expect_equal(res$results$.violation_count[1], 1)
})
