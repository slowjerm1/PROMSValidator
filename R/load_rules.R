#' Load validation rules from YAML files
#'
#' @param rule_path Directory containing YAML rule files (default: package `inst/rules`).
#' @param instruments Optional character vector of instrument names to filter.
#' @return A tibble with one row per rule, including metadata.
#' @export
#' @importFrom yaml read_yaml
#' @importFrom purrr map list_flatten
#' @importFrom tidyr hoist
#' @importFrom dplyr filter tibble
load_rules <- function(rule_path = system.file("rules", package = "PROMsValidator"),
                       instruments = NULL) {
  # List all YAML files
  yaml_files <- list.files(rule_path, pattern = "\\.ya?ml$", full.names = TRUE)
  if (length(yaml_files) == 0) stop("No YAML rule files found in ", rule_path)

  # Read all rules into a list
  rules_list <- purrr::map(yaml_files, yaml::read_yaml)
  all_rules <- purrr::list_flatten(rules_list)

  # Convert to tibble
  rules_df <- dplyr::tibble(
    rule_id = names(all_rules),
    rule = all_rules
  ) %>%
    tidyr::hoist(rule,
                 rule_name      = "rule_name",
                 version        = "version",
                 instrument     = "instrument",
                 category       = "category",
                 severity       = "severity",
                 description    = "description",
                 data_elements  = "data_elements",
                 validation_logic = "validation_logic",
                 message        = "message",
                 reference      = "reference",
                 enabled        = "enabled",
                 threshold      = "threshold"
    )

  # Ensure 'enabled' is logical and has a default
  if ("enabled" %in% names(rules_df)) {
    rules_df$enabled <- as.logical(rules_df$enabled)
    rules_df$enabled[is.na(rules_df$enabled)] <- TRUE
  } else {
    rules_df$enabled <- TRUE
  }

  # Filter by instrument if requested
  if (!is.null(instruments)) {
    rules_df <- rules_df %>% dplyr::filter(instrument %in% instruments)
  }

  return(rules_df)
}
