#' Load validation rules from YAML files
#'
#' @param rule_path Directory containing YAML rule files (default: package `inst/rules`).
#' @param instruments Optional character vector of instrument names to filter.
#' @return A tibble with one row per valid rule, including metadata.
#' @export
#' @importFrom yaml read_yaml
#' @importFrom purrr map list_flatten
#' @importFrom tidyr hoist
#' @importFrom dplyr filter tibble bind_rows
load_rules <- function(rule_path = system.file("rules", package = "PROMsValidator"),
                       instruments = NULL) {
  # Define required fields for each rule
  required_fields <- c("rule_id", "instrument", "category", "severity",
                       "validation_logic", "message", "data_elements", "enabled")
  
  yaml_files <- list.files(rule_path, pattern = "\\.ya?ml$", full.names = TRUE)
  if (length(yaml_files) == 0) stop("No YAML rule files found in ", rule_path)

  # Helper to validate a single rule
  validate_rule <- function(rule, rule_id) {
    missing <- setdiff(required_fields, names(rule))
    if (length(missing) > 0) {
      warning(sprintf("Rule '%s' skipped – missing fields: %s",
                      rule_id, paste(missing, collapse = ", ")))
      return(NULL)
    }
    # Check that data_elements is a non‑empty list
    if (!is.list(rule$data_elements) || length(rule$data_elements) == 0) {
      warning(sprintf("Rule '%s' skipped – data_elements must be a non‑empty list", rule_id))
      return(NULL)
    }
    # Check that enabled is logical
    if (!is.logical(rule$enabled)) {
      warning(sprintf("Rule '%s' skipped – 'enabled' must be TRUE/FALSE", rule_id))
      return(NULL)
    }
    rule
  }

  # Read and validate all rules
  valid_rules <- list()
  for (file in yaml_files) {
    file_rules <- yaml::read_yaml(file)
    for (rule_id in names(file_rules)) {
      rule <- file_rules[[rule_id]]
      validated <- validate_rule(rule, rule_id)
      if (!is.null(validated) && isTRUE(validated$enabled)) {
        valid_rules[[rule_id]] <- validated
      }
    }
  }

  if (length(valid_rules) == 0) {
    stop("No valid enabled rules found in ", rule_path)
  }

  # Convert to tibble (simplified – we only need key columns for validation)
  rules_df <- dplyr::tibble(
    rule_id = names(valid_rules),
    rule = valid_rules
  ) %>%
    tidyr::hoist(rule,
                 instrument     = "instrument",
                 category       = "category",
                 severity       = "severity",
                 validation_logic = "validation_logic",
                 message        = "message",
                 data_elements  = "data_elements",
                 threshold      = "threshold"
    )

  # Filter by instrument if requested
  if (!is.null(instruments)) {
    rules_df <- rules_df %>% dplyr::filter(instrument %in% instruments)
  }

  return(rules_df)
}