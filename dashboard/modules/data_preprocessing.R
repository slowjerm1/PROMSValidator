#' Preprocess uploaded PROMs data
#'
#' Reads a file (CSV, Excel, or RDS), standardises column names,
#' ensures patient_id and record_id exist, and converts date columns.
#'
#' @param uploaded_file The input object from `shiny::fileInput`.
#' @return A cleaned data frame ready for validation.
preprocess_proms_data <- function(uploaded_file) {
  ext <- tolower(tools::file_ext(uploaded_file$name))
  
  # Read file based on extension
  data <- switch(ext,
    "csv"  = readr::read_csv(uploaded_file$datapath, show_col_types = FALSE),
    "xlsx" = readxl::read_excel(uploaded_file$datapath),
    "xls"  = readxl::read_excel(uploaded_file$datapath),
    "rds"  = readRDS(uploaded_file$datapath),
    stop("Unsupported file type: ", ext)
  )
  
  # Convert to data.frame (tibble to plain data.frame for consistency)
  data <- as.data.frame(data)
  
  # Standardise column names: lowercase, replace non-alphanumeric with underscore
  names(data) <- tolower(gsub("[^a-z0-9]+", "_", names(data)))
  
  # Ensure required identifier columns exist
  if (!"patient_id" %in% names(data)) {
    if ("patientid" %in% names(data)) {
      names(data)[names(data) == "patientid"] <- "patient_id"
    } else {
      data$patient_id <- paste0("PAT", sprintf("%06d", seq_len(nrow(data))))
    }
  }
  
  if (!"record_id" %in% names(data)) {
    if ("recordid" %in% names(data)) {
      names(data)[names(data) == "recordid"] <- "record_id"
    } else {
      data$record_id <- paste0("REC", sprintf("%09d", seq_len(nrow(data))))
    }
  }
  
  # Convert columns that look like dates
  date_cols <- grep("date|time|timestamp", names(data), value = TRUE, ignore.case = TRUE)
  if (length(date_cols) > 0) {
    for (col in date_cols) {
      # Try multiple orders; silent failures leave column unchanged
      parsed <- tryCatch({
        lubridate::parse_date_time(data[[col]], 
                                       orders = c("ymd", "dmy", "mdy", "ymd HMS", "dmy HMS"),
                                       quiet = TRUE)
      }, error = function(e) NA)
      
      if (!all(is.na(parsed))) {
        data[[col]] <- parsed
      }
    }
  }
  
  return(data)
}

#' Detect which instruments are present based on column names
#'
#' @param data A data frame with PROMs data
#' @return Character vector of detected instruments
detect_instruments <- function(data) {
  instruments <- c()
  
  # EQ-5D detection
  eq5d_pattern <- "^mobility|^self_care|^usual_activities|^pain|^anxiety|^vas"
  if (any(grepl(eq5d_pattern, names(data)))) {
    instruments <- c(instruments, "EQ-5D-5L")
  }
  
  # PHQ-9 detection
  if (any(grepl("^phq", names(data)))) {
    instruments <- c(instruments, "PHQ-9")
  }
  
  # Oxford Knee Score detection
  if (any(grepl("^oks", names(data)))) {
    instruments <- c(instruments, "Oxford Knee Score")
  }
  
  return(instruments)
}

#' Calculate completeness (percentage missing) per column
#'
#' @param data A data frame
#' @param instruments Character vector of detected instruments
#' @return Data frame with missing percentages
calculate_completeness <- function(data, instruments) {
  # Only consider columns relevant to detected instruments
  relevant_cols <- c()
  
  if ("EQ-5D-5L" %in% instruments) {
    relevant_cols <- c(relevant_cols, "mobility", "self_care", "usual_activities", "pain", "anxiety", "vas")
  }
  if ("PHQ-9" %in% instruments) {
    relevant_cols <- c(relevant_cols, paste0("phq", 1:9))
  }
  if ("Oxford Knee Score" %in% instruments) {
    relevant_cols <- c(relevant_cols, paste0("oks", 1:12))
  }
  
  # Filter to existing columns
  relevant_cols <- relevant_cols[relevant_cols %in% names(data)]
  
  if (length(relevant_cols) == 0) {
    # If no relevant columns, compute for all columns
    missing_pct <- sapply(data, function(col) mean(is.na(col)) * 100)
  } else {
    missing_pct <- sapply(data[, relevant_cols], function(col) mean(is.na(col)) * 100)
  }
  
  data.frame(
    variable = names(missing_pct),
    missing_pct = unname(missing_pct)
  )
}

#' Calculate timeliness (example: based on date columns if present)
#'
#' @param data A data frame with PROMs data
#' @return List with timeliness metrics
calculate_timeliness <- function(data) {
  if (all(c("date_pre", "date_post") %in% names(data))) {
    intervals <- as.numeric(difftime(data$date_post, data$date_pre, units = "days"))
    list(
      mean_interval = mean(intervals, na.rm = TRUE),
      median_interval = median(intervals, na.rm = TRUE),
      outside_window = sum(intervals < 90 | intervals > 365, na.rm = TRUE),
      total_assessments = length(intervals)
    )
  } else if ("assessment_date" %in% names(data)) {
    # Single date column - calculate assessment frequency
    dates <- data$assessment_date
    if (length(unique(dates)) > 1) {
      intervals <- as.numeric(diff(sort(dates)))
      list(
        mean_interval = mean(intervals, na.rm = TRUE),
        median_interval = median(intervals, na.rm = TRUE),
        outside_window = NA,  # Not applicable for single date
        total_assessments = length(dates)
      )
    } else {
      list(
        mean_interval = NA,
        median_interval = NA,
        outside_window = NA,
        total_assessments = length(dates)
      )
    }
  } else {
    list(
      mean_interval = NA,
      median_interval = NA,
      outside_window = NA,
      total_assessments = nrow(data)
    )
  }
}

#' Aggregate by provider (if provider column exists)
#'
#' @param data Original data frame
#' @param results Validation results
#' @return Data frame aggregated by provider
aggregate_by_provider <- function(data, results) {
  if (!"provider" %in% names(data)) {
    return(NULL)
  }
  
  # Match validation results to original data
  if (is.data.frame(results)) {
    data_with_results <- data
    
    # Identify record ID column
    record_col <- if ("record_id" %in% names(results)) "record_id" else "id"
    
    # Identify violation count columns
    viol_col <- if (".violation_count" %in% names(results)) ".violation_count" else if ("violation_count" %in% names(results)) "violation_count" else NULL
    crit_col <- if (".critical_count" %in% names(results)) ".critical_count" else if ("critical_count" %in% names(results)) "critical_count" else NULL
    
    if (!is.null(viol_col) && !is.null(crit_col)) {
      violation_counts <- results[, c(record_col, viol_col, crit_col)]
      names(violation_counts) <- c("record_id", "v_count", "c_count")
      
      data_with_results <- data_with_results %>%
        dplyr::left_join(violation_counts, by = "record_id")
      
      data_with_results$v_count[is.na(data_with_results$v_count)] <- 0
      data_with_results$c_count[is.na(data_with_results$c_count)] <- 0
      
      provider_stats <- data_with_results %>%
        dplyr::group_by(provider) %>%
        dplyr::summarise(
          records = dplyr::n(),
          violations = sum(v_count > 0, na.rm = TRUE),
          critical = sum(c_count > 0, na.rm = TRUE),
          violation_rate = sum(v_count > 0, na.rm = TRUE) / dplyr::n(),
          .groups = "drop"
        )
      return(provider_stats)
    }
  }
  
  # Default if results missing or incorrect
  provider_stats <- data %>%
    dplyr::group_by(provider) %>%
    dplyr::summarise(
      records = dplyr::n(),
      violations = 0,
      critical = 0,
      violation_rate = 0,
      .groups = "drop"
    )
  
  return(provider_stats)
}

#' Aggregate by instrument (requires detailed violations and rule metadata)
#'
#' @param data Original data frame
#' @param results Validation results
#' @return Data frame aggregated by instrument
aggregate_by_instrument <- function(data, results) {
  # Detect instruments in the data
  instruments <- detect_instruments(data)
  
  # Calculate records per instrument
  instrument_stats <- data.frame()
  
  for (instrument in instruments) {
    if (instrument == "EQ-5D-5L") {
      cols <- c("mobility", "self_care", "usual_activities", "pain", "anxiety", "vas")
    } else if (instrument == "PHQ-9") {
      cols <- paste0("phq", 1:9)
    } else if (instrument == "Oxford Knee Score") {
      cols <- paste0("oks", 1:12)
    }
    
    # Count complete records for this instrument
    existing_cols <- cols[cols %in% names(data)]
    if (length(existing_cols) > 0) {
      complete_records <- sum(complete.cases(data[, existing_cols]))
      total_records <- nrow(data)
      
      instrument_stats <- rbind(instrument_stats, data.frame(
        instrument = instrument,
        total_records = total_records,
        complete_records = complete_records,
        completion_rate = complete_records / total_records,
        violations = 0,  # Would be populated from actual validation results
        violation_rate = 0
      ))
    }
  }
  
  return(instrument_stats)
}
