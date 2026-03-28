#' Validate PROMs data against instrument-specific rules
#'
#' @param data A data.frame containing PROM responses. Must include columns matching rule `data_elements`.
#' @param instruments Character vector of instruments to validate. If NULL, all rules are applied.
#' @param rule_repository Either a path to YAML files or a rules dataframe from `load_rules`.
#' @param return_type One of "full", "summary", "violations_only".
#' @return A list with components: results (row‑level flags), detailed_violations, summary.
#' @export
#' @importFrom dplyr select mutate bind_rows filter
validate_proms_data <- function(data,
                                instruments = NULL,
                                rule_repository = system.file("rules", package = "PROMsValidator"),
                                return_type = "full") {
  # Load rules if path given
  if (is.character(rule_repository)) {
    rules <- load_rules(rule_repository, instruments)
  } else {
    rules <- rule_repository
    if (!is.null(instruments)) {
      rules <- rules %>% dplyr::filter(instrument %in% instruments)
    }
  }
  
  # Filter only enabled rules
  if ("enabled" %in% names(rules)) {
    rules <- rules %>% dplyr::filter(enabled)
  }

  # Ensure required identifier columns exist
  if (!"patient_id" %in% names(data)) data$patient_id <- NA_character_
  if (!"record_id" %in% names(data)) data$record_id <- paste0("ROW", seq_len(nrow(data)))

  n <- nrow(data)
  results <- data %>%
    dplyr::select(patient_id, record_id) %>%
    dplyr::mutate(
      .violation_count = 0L,
      .critical_count = 0L,
      .warning_count = 0L
    )

  detailed_list <- list()

  # Define category order for the diagram (optional, but nice)
  category_order <- c("syntactic", "range", "logical", "temporal")
  # Ensure we only process categories that exist in rules
  categories <- intersect(category_order, unique(rules$category))

  # Loop over categories as shown in Figure 4.3
  for (cat in categories) {
    cat_rules <- rules %>% dplyr::filter(category == cat)

    for (i in seq_len(nrow(cat_rules))) {
      rule <- cat_rules[i, ]

      # Extract required column names safely
      req_cols <- tryCatch({
        if (is.list(rule$data_elements[[1]])) {
          purrr::map_chr(rule$data_elements[[1]], "name")
        } else {
          as.character(rule$data_elements[[1]])
        }
      }, error = function(e) "unknown")
      
      missing <- setdiff(req_cols, names(data))
      if (length(missing) > 0 && !all(missing == "unknown")) {
        warning(sprintf("Rule %s: missing columns: %s",
                        rule$rule_id, paste(missing, collapse = ", ")))
        next
      }

      # Parse and evaluate condition
      condition_expr <- parse(text = rule$validation_logic)

      violation <- tryCatch({
        eval(condition_expr, envir = list(data = data))
      }, error = function(e) {
        warning(sprintf("Rule %s evaluation error: %s", rule$rule_id, e$message))
        rep(FALSE, n)
      })

      # Ensure logical and handle scalar results
      if (!is.logical(violation)) violation <- as.logical(violation)
      if (length(violation) == 1) {
        # Recycle scalar result to full length
        violation <- rep(violation, n)
      }
      violation[is.na(violation)] <- FALSE

      if (any(violation)) {
        # Update counts
        results$.violation_count[violation] <- results$.violation_count[violation] + 1L
        if (rule$severity == "critical") {
          results$.critical_count[violation] <- results$.critical_count[violation] + 1L
        } else {
          results$.warning_count[violation] <- results$.warning_count[violation] + 1L
        }

        # Log detailed violations
        detailed_list[[length(detailed_list) + 1]] <- data.frame(
          patient_id = data$patient_id[violation],
          record_id  = data$record_id[violation],
          rule_id    = rule$rule_id,
          rule_name  = rule$rule_name,
          severity   = rule$severity,
          message    = rule$message,
          stringsAsFactors = FALSE
        )
      }
    }
  }

  detailed <- if (length(detailed_list) > 0) dplyr::bind_rows(detailed_list) else data.frame()

  summary <- list(
    total_records = n,
    records_with_violations = sum(results$.violation_count > 0),
    total_violations = sum(results$.violation_count),
    critical_violations = sum(results$.critical_count),
    warning_violations = sum(results$.warning_count),
    violation_rate = sum(results$.violation_count > 0) / n,
    rules_applied = nrow(rules)
  )

  out <- list(results = results, detailed_violations = detailed, summary = summary)
  class(out) <- "proms_validation"

  if (return_type == "summary") return(summary)
  if (return_type == "violations_only") return(detailed)
  return(out)
}