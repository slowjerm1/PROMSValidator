#' Audit Logging System for Rule Changes
#' 
#' Provides comprehensive logging of all rule modifications with detailed tracking

#' Create audit log entry
#'
#' @param action Character string describing the action (create, update, delete, enable, disable)
#' @param rule_id Character string with the rule identifier
#' @param old_value List or character representing the previous state
#' @param new_value List or character representing the new state
#' @param user Character string with user identifier (optional)
#' @param session_id Character string with session identifier (optional)
#' @return Logical TRUE if logging successful
#' @export
log_rule_change <- function(action, rule_id, old_value = NULL, new_value = NULL, 
                            user = NULL, session_id = NULL) {
  
  # Get current timestamp
  timestamp <- Sys.time()
  
  # Get user info if not provided
  if (is.null(user)) {
    user <- Sys.getenv("USER", unset = "unknown")
  }
  
  if (is.null(session_id)) {
    session_id <- paste0("session_", sample(10000:99999, 1))
  }
  
  # Prepare log entry
  log_entry <- list(
    timestamp = timestamp,
    user = user,
    session_id = session_id,
    action = action,
    rule_id = rule_id,
    old_value = jsonlite::toJSON(old_value, auto_unbox = TRUE),
    new_value = jsonlite::toJSON(new_value, auto_unbox = TRUE),
    ip_address = if(exists(".shiny")) {
      tryCatch({
        if(!is.null(shiny::getDefaultReactiveDomain())) {
          shiny::getDefaultReactiveDomain()$clientData$url_search
        } else {
          "unknown"
        }
      }, error = function(e) "unknown")
    } else {
      "unknown"
    }
  )
  
  # Ensure audit directory exists
  audit_dir <- "inst/audit_logs"
  if (!dir.exists(audit_dir)) {
    dir.create(audit_dir, recursive = TRUE)
  }
  
  # Create log file for current date
  log_file <- file.path(audit_dir, paste0("audit_", format(Sys.Date(), "%Y%m%d"), ".json"))
  
  # Append to log file
  tryCatch({
    # Convert to JSON line
    json_line <- jsonlite::toJSON(log_entry, auto_unbox = TRUE)
    
    # Append to file (create if doesn't exist)
    cat(json_line, "\n", file = log_file, append = TRUE)
    
    return(TRUE)
  }, error = function(e) {
    warning("Failed to write audit log: ", e$message)
    return(FALSE)
  })
}

#' Read audit log entries
#'
#' @param date Date to read logs for (default: today)
#' @param user Filter by user (optional)
#' @param action Filter by action (optional)
#' @param rule_id Filter by rule_id (optional)
#' @return Data frame of audit entries
#' @export
read_audit_log <- function(date = Sys.Date(), user = NULL, action = NULL, rule_id = NULL) {
  audit_dir <- "inst/audit_logs"
  log_file <- file.path(audit_dir, paste0("audit_", format(date, "%Y%m%d"), ".json"))
  
  if (!file.exists(log_file)) {
    return(data.frame())
  }
  
  tryCatch({
    # Read JSON lines
    lines <- readLines(log_file)
    
    # Parse each line
    entries <- lapply(lines, function(line) {
      tryCatch({
        jsonlite::fromJSON(line)
      }, error = function(e) NULL)
    })
    
    # Remove NULL entries
    entries <- Filter(Negate(is.null), entries)
    
    if (length(entries) == 0) {
      return(data.frame())
    }
    
    # Convert to data frame
    df <- do.call(rbind, lapply(entries, data.frame, stringsAsFactors = FALSE))
    
    # Apply filters
    if (!is.null(user)) {
      df <- df[df$user == user, ]
    }
    
    if (!is.null(action)) {
      df <- df[df$action == action, ]
    }
    
    if (!is.null(rule_id)) {
      df <- df[df$rule_id == rule_id, ]
    }
    
    return(df)
    
  }, error = function(e) {
    warning("Failed to read audit log: ", e$message)
    return(data.frame())
  })
}

#' Get audit summary statistics
#'
#' @param days Number of days to include in summary (default: 7)
#' @return List with summary statistics
#' @export
audit_summary <- function(days = 7) {
  all_entries <- data.frame()
  
  # Collect logs for specified days
  for (i in 0:(days-1)) {
    date <- Sys.Date() - i
    day_entries <- read_audit_log(date)
    if (nrow(day_entries) > 0) {
      all_entries <- rbind(all_entries, day_entries)
    }
  }
  
  if (nrow(all_entries) == 0) {
    return(list(
      total_changes = 0,
      actions_by_type = list(),
      users_by_activity = list(),
      rules_by_changes = list(),
      timeline = data.frame()
    ))
  }
  
  # Calculate statistics
  summary_stats <- list(
    total_changes = nrow(all_entries),
    actions_by_type = as.list(table(all_entries$action)),
    users_by_activity = as.list(table(all_entries$user)),
    rules_by_changes = as.list(head(sort(table(all_entries$rule_id), decreasing = TRUE), 10)),
    timeline = aggregate(. ~ timestamp, all_entries, length)
  )
  
  return(summary_stats)
}

#' Clean old audit logs
#'
#' @param days_to_keep Number of days to keep logs (default: 90)
#' @return Number of files cleaned
#' @export
clean_audit_logs <- function(days_to_keep = 90) {
  audit_dir <- "inst/audit_logs"
  if (!dir.exists(audit_dir)) {
    return(0)
  }
  
  # Get all audit log files
  log_files <- list.files(audit_dir, pattern = "^audit_.*\\.json$", full.names = TRUE)
  
  # Calculate cutoff date
  cutoff_date <- Sys.Date() - days_to_keep
  
  cleaned_count <- 0
  
  for (file in log_files) {
    # Extract date from filename
    filename <- basename(file)
    date_str <- gsub("audit_(.*)\\.json", "\\1", filename)
    
    tryCatch({
      file_date <- as.Date(date_str, format = "%Y%m%d")
      
      if (file_date < cutoff_date) {
        file.remove(file)
        cleaned_count <- cleaned_count + 1
      }
    }, error = function(e) {
      warning("Could not parse date from file: ", filename)
    })
  }
  
  return(cleaned_count)
}
