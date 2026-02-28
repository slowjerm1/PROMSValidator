#!/usr/bin/env Rscript

#' Check and Validate PROMs Rules
#' 
#' This script validates all YAML rule files in the inst/rules/ directory
#' and supports both simple and complex rule structures.

library(yaml)
library(dplyr)
library(tidyr)

# Function to validate a single rule file (handles both simple and complex structures)
validate_rule_file <- function(file_path, instrument_name) {
  cat("Checking", instrument_name, "rules...\n")
  
  tryCatch({
    rules <- yaml::read_yaml(file_path)
    
    # Check if this is a complex rule structure (like PHQ-9)
    if (any(grepl("^PHQ9_SYN_|^EQ5D_SYN_|^OKS_SYN_", names(rules)))) {
      return(validate_complex_rules(rules, instrument_name))
    } else {
      return(validate_simple_rules(rules, instrument_name))
    }
    
  }, error = function(e) {
    cat("  ❌ Error reading YAML file:", e$message, "\n")
    return(FALSE)
  })
}

# Validate simple rule structure (like EQ-5D, OKS)
validate_simple_rules <- function(rules, instrument_name) {
  # Check required top-level fields
  required_fields <- c("instrument", "description", "required_fields", "rules")
  missing_fields <- setdiff(required_fields, names(rules))
  
  if (length(missing_fields) > 0) {
    cat("  ❌ Missing required fields:", paste(missing_fields, collapse = ", "), "\n")
    return(FALSE)
  }
  
  # Check instrument name matches
  if (rules$instrument != instrument_name) {
    cat("  ❌ Instrument name mismatch. File name suggests", instrument_name, 
        "but rules contain", rules$instrument, "\n")
    return(FALSE)
  }
  
  # Check required_fields is not empty
  if (length(rules$required_fields) == 0) {
    cat("  ❌ No required fields specified\n")
    return(FALSE)
  }
  
  # Check rules exist
  if (length(rules$rules) == 0) {
    cat("  ❌ No validation rules defined\n")
    return(FALSE)
  }
  
  # Validate each rule
  rule_errors <- 0
  for (i in seq_along(rules$rules)) {
    rule <- rules$rules[[i]]
    
    # Check required rule fields
    if (!"name" %in% names(rule)) {
      cat("  ❌ Rule", i, "missing 'name' field\n")
      rule_errors <- rule_errors + 1
    }
    
    if (!"type" %in% names(rule)) {
      cat("  ❌ Rule", rule$name, "missing 'type' field\n")
      rule_errors <- rule_errors + 1
    }
    
    # Check specific rule types
    if (rule$type == "range") {
      if (!all(c("min", "max") %in% names(rule))) {
        cat("  ❌ Range rule", rule$name, "missing 'min' or 'max' field\n")
        rule_errors <- rule_errors + 1
      }
      if (!is.null(rule$min) && !is.null(rule$max) && rule$min >= rule$max) {
        cat("  ❌ Range rule", rule$name, "has min >= max\n")
        rule_errors <- rule_errors + 1
      }
    }
    
    if (rule$type == "choice") {
      if (!"choices" %in% names(rule)) {
        cat("  ❌ Choice rule", rule$name, "missing 'choices' field\n")
        rule_errors <- rule_errors + 1
      }
    }
    
    if (rule$type == "completeness") {
      if (!"fields" %in% names(rule)) {
        cat("  ❌ Completeness rule", rule$name, "missing 'fields' field\n")
        rule_errors <- rule_errors + 1
      }
    }
  }
  
  if (rule_errors == 0) {
    cat("  ✅", length(rules$rules), "rules validated successfully\n")
    cat("  📋 Required fields:", paste(rules$required_fields, collapse = ", "), "\n")
    return(TRUE)
  } else {
    cat("  ❌", rule_errors, "rule validation errors found\n")
    return(FALSE)
  }
}

# Validate complex rule structure (like PHQ-9, EQ-5D, OKS)
validate_complex_rules <- function(rules, instrument_name) {
  cat("  🔍 Detected complex rule structure\n")
  
  # Count rules by category
  rule_ids <- names(rules)
  total_rules <- length(rule_ids)
  
  # Check for required fields in each rule
  rule_errors <- 0
  for (rule_id in rule_ids) {
    rule <- rules[[rule_id]]
    
    # Comprehensive required fields for complete YAML structure
    required_rule_fields <- c(
      "rule_id", "rule_name", "version", "instrument", "category", "severity",
      "description", "data_elements", "validation_logic", "message", "reference",
      "enabled"
    )
    missing_rule_fields <- setdiff(required_rule_fields, names(rule))
    
    if (length(missing_rule_fields) > 0) {
      cat("  ❌ Rule", rule_id, "missing required fields:", paste(missing_rule_fields, collapse = ", "), "\n")
      rule_errors <- rule_errors + 1
    }
    
    # Check optional fields are present (optional fields are not required for validation)
    # Optional fields: created_date, modified_date, threshold, condition
    # These are not validated as they are optional for research use
    
    # Check data_elements structure
    if (!"data_elements" %in% names(rule) || length(rule$data_elements) == 0) {
      cat("  ❌ Rule", rule_id, "missing data_elements\n")
      rule_errors <- rule_errors + 1
    } else {
      # Check each data element has required fields
      for (i in seq_along(rule$data_elements)) {
        data_elem <- rule$data_elements[[i]]
        if (!"name" %in% names(data_elem)) {
          cat("  ❌ Rule", rule_id, "data element", i, "missing 'name'\n")
          rule_errors <- rule_errors + 1
        }
        # Optional fields: type, required
      }
    }
    
    # Check validation_logic exists and is not empty
    if (!"validation_logic" %in% names(rule) || is.null(rule$validation_logic) || rule$validation_logic == "") {
      cat("  ❌ Rule", rule_id, "missing or empty validation_logic\n")
      rule_errors <- rule_errors + 1
    }
    
    # Check enabled is boolean
    if ("enabled" %in% names(rule) && !is.logical(rule$enabled)) {
      cat("  ❌ Rule", rule_id, "'enabled' field must be boolean\n")
      rule_errors <- rule_errors + 1
    }
    
    # Check category is valid
    valid_categories <- c("syntactic", "range", "logical", "temporal")
    if ("category" %in% names(rule) && !rule$category %in% valid_categories) {
      cat("  ❌ Rule", rule_id, "has invalid category:", rule$category, "\n")
      rule_errors <- rule_errors + 1
    }
    
    # Check severity is valid
    valid_severities <- c("critical", "warning", "info")
    if ("severity" %in% names(rule) && !rule$severity %in% valid_severities) {
      cat("  ❌ Rule", rule_id, "has invalid severity:", rule$severity, "\n")
      rule_errors <- rule_errors + 1
    }
  }
  
  if (rule_errors == 0) {
    cat("  ✅", total_rules, "complex rules validated successfully\n")
    return(TRUE)
  } else {
    cat("  ❌", rule_errors, "complex rule validation errors found\n")
    return(FALSE)
  }
}

# Main validation function
check_all_rules <- function() {
  cat("=== PROMs Validator Rule Check ===\n\n")
  
  rules_dir <- "inst/rules"
  
  if (!dir.exists(rules_dir)) {
    cat("❌ Rules directory not found:", rules_dir, "\n")
    return(FALSE)
  }
  
  # Find all rule files
  rule_files <- list.files(rules_dir, pattern = "_rules\\.yml$", full.names = TRUE)
  
  if (length(rule_files) == 0) {
    cat("❌ No rule files found in", rules_dir, "\n")
    return(FALSE)
  }
  
  cat("Found", length(rule_files), "rule files:\n")
  for (file in rule_files) {
    cat("  -", basename(file), "\n")
  }
  cat("\n")
  
  # Validate each rule file
  results <- list()
  for (file in rule_files) {
    instrument_name <- gsub("_rules\\.yml$", "", basename(file))
    results[[instrument_name]] <- validate_rule_file(file, instrument_name)
    cat("\n")
  }
  
  # Summary
  cat("=== Validation Summary ===\n")
  valid_count <- sum(unlist(results))
  total_count <- length(results)
  
  cat("Valid rule files:", valid_count, "/", total_count, "\n")
  
  if (valid_count == total_count) {
    cat("🎉 All rule files are valid!\n")
    return(TRUE)
  } else {
    cat("❌ Some rule files have issues. Please fix before using.\n")
    return(FALSE)
  }
}

# Create summary table of all rules (handles both structures)
create_rule_summary <- function() {
  cat("=== Rule Summary ===\n\n")
  
  rules_dir <- "inst/rules"
  rule_files <- list.files(rules_dir, pattern = "_rules\\.yml$", full.names = TRUE)
  
  # Initialize summary data frame
  summary_data <- data.frame()
  
  for (file in rule_files) {
    instrument_name <- gsub("_rules\\.yml$", "", basename(file))
    
    tryCatch({
      rules <- yaml::read_yaml(file)
      
      # Check if this is complex structure
      if (any(grepl("^PHQ9_SYN_|^EQ5D_SYN_|^OKS_SYN_|^PHQ9_RAN_|^EQ5D_RAN_|^OKS_RAN_|^PHQ9_LOG_|^EQ5D_LOG_|^OKS_LOG_|^PHQ9_TEM_|^EQ5D_TEM_|^OKS_TEM_", names(rules)))) {
        # Complex structure - count by category
        rule_ids <- names(rules)
        categories <- sapply(rules[rule_ids], function(r) r$category %||% "unknown")
        category_counts <- table(categories)
        
        # Create row with all categories
        row_data <- data.frame(
          instrument = instrument_name,
          logical = as.numeric(category_counts["logical"] %||% 0),
          range = as.numeric(category_counts["range"] %||% 0),
          syntactic = as.numeric(category_counts["syntactic"] %||% 0),
          temporal = as.numeric(category_counts["temporal"] %||% 0),
          Total = length(rule_ids),
          stringsAsFactors = FALSE
        )
        
        summary_data <- rbind(summary_data, row_data)
      }
      
    }, error = function(e) {
      cat("Error processing", file, ":", e$message, "\n")
    })
  }
  
  # Add total row
  if (nrow(summary_data) > 0) {
    total_row <- data.frame(
      instrument = "Total",
      logical = sum(summary_data$logical),
      range = sum(summary_data$range),
      syntactic = sum(summary_data$syntactic),
      temporal = sum(summary_data$temporal),
      Total = sum(summary_data$Total),
      stringsAsFactors = FALSE
    )
    summary_data <- rbind(summary_data, total_row)
    
    # Print as tibble format
    print(as_tibble(summary_data))
  }
}

# Test rule loading with PROMsValidator package
test_rule_loading <- function() {
  cat("=== Testing Rule Loading ===\n\n")
  
  instruments <- c("eq5d", "phq9", "oks")
  
  for (instrument in instruments) {
    cat("Testing", instrument, "rule loading...\n")
    
    tryCatch({
      # Check if load_rules function exists
      if (exists("load_rules")) {
        rules <- load_rules(instrument)
        cat("  ✅ Successfully loaded", instrument, "rules\n")
        cat("  📋 Found", length(rules$rules), "validation rules\n")
        cat("  📋 Required fields:", paste(rules$required_fields, collapse = ", "), "\n")
      } else {
        cat("  ⚠️  load_rules function not found - package not built yet\n")
        cat("  💡 To test rule loading, build the PROMsValidator package first:\n")
        cat("     devtools::install() or devtools::load_all()\n")
      }
    }, error = function(e) {
      cat("  ❌ Failed to load", instrument, "rules:", e$message, "\n")
    })
    cat("\n")
  }
}

# Main execution
if (interactive()) {
  cat("Running in interactive mode...\n\n")
}

# Run validation
all_valid <- check_all_rules()

# Create summary
if (all_valid) {
  create_rule_summary()
  cat("\n")
  test_rule_loading()
}

cat("\n=== Rule Check Complete ===\n")
