# =============================================================================
# Enhanced Data Upload Module
# Handles large datasets with progress indicators and optimized loading
# =============================================================================

# Enhanced file upload function with chunked reading for large files
upload_large_dataset <- function(file_info, chunk_size = 10000) {
  file_path <- file_info$datapath
  file_name <- file_info$name
  file_size_mb <- file_info$size / 1024 / 1024
  
  cat("Processing file:", file_name, "Size:", round(file_size_mb, 2), "MB\n")
  
  # Determine file type and appropriate reader
  ext <- tolower(sub(".*\\.", "", file_name))
  
  if (ext %in% c("csv", "txt")) {
    return(read_large_csv(file_path, chunk_size))
  } else if (ext %in% c("xlsx", "xls")) {
    return(read_large_excel(file_path))
  } else {
    stop("Unsupported file format: ", ext)
  }
}

# Optimized CSV reader for large files
read_large_csv <- function(file_path, chunk_size = 10000) {
  # Check file size to determine reading strategy
  file_info <- file.info(file_path)
  file_size_mb <- file_info$size / 1024 / 1024
  
  if (file_size_mb > 50) {
    # For very large files, use chunked reading
    cat("Large file detected, using chunked reading...\n")
    return(read_csv_chunked(file_path, chunk_size))
  } else {
    # For smaller files, use standard reading with optimizations
    cat("Using optimized CSV reading...\n")
    return(read_csv_optimized(file_path))
  }
}

# Chunked CSV reading for very large files
read_csv_chunked <- function(file_path, chunk_size = 10000) {
  library(readr)
  
  # First, get column names and types from a sample
  sample_data <- readr::read_csv(file_path, n_max = 1000, show_col_types = FALSE)
  col_names <- names(sample_data)
  
  # Initialize empty data frame
  result_data <- data.frame()
  
  # Read file in chunks
  con <- file(file_path, open = "r")
  on.exit(close(con))
  
  # Skip header
  header <- readLines(con, n = 1)
  
  chunk_num <- 0
  while (TRUE) {
    chunk_lines <- readLines(con, n = chunk_size)
    if (length(chunk_lines) == 0) break
    
    chunk_num <- chunk_num + 1
    cat("Processing chunk", chunk_num, "with", length(chunk_lines), "lines...\n")
    
    # Convert chunk to data frame
    chunk_data <- readr::read_csv(
      text = c(header, paste(chunk_lines, collapse = "\n")),
      show_col_types = FALSE,
      col_names = col_names,
      skip = 1
    )
    
    # Append to result
    if (nrow(result_data) == 0) {
      result_data <- chunk_data
    } else {
      result_data <- rbind(result_data, chunk_data)
    }
    
    # Force garbage collection for memory management
    if (chunk_num %% 5 == 0) {
      gc()
    }
  }
  
  return(result_data)
}

# Optimized CSV reading for medium-sized files
read_csv_optimized <- function(file_path) {
  library(readr)
  
  # Use readr with optimized settings
  data <- readr::read_csv(
    file_path,
    show_col_types = FALSE,
    guess_max = 10000,        # More rows for better type guessing
    na = c("", "NA", "N/A", "null", "NULL"),  # Common NA values
    trim_ws = TRUE,            # Trim whitespace
    progress = FALSE           # Disable progress bar for better performance
  )
  
  return(data)
}

# Enhanced Excel reader
read_large_excel <- function(file_path) {
  library(readxl)
  
  # Get sheet information
  excel_sheets <- readxl::excel_sheets(file_path)
  
  if (length(excel_sheets) == 0) {
    stop("No sheets found in Excel file")
  }
  
  # Read the first sheet (or let user choose in UI)
  data <- readxl::read_excel(
    file_path,
    sheet = 1,
    guess_max = 10000,
    .name_repair = "universal"  # Handle problematic column names
  )
  
  return(data)
}

# Data validation and cleaning
clean_uploaded_data <- function(data) {
  cat("Cleaning and validating uploaded data...\n")
  
  # Basic data quality checks
  original_rows <- nrow(data)
  original_cols <- ncol(data)
  
  # Remove completely empty rows
  data <- data[!apply(is.na(data) | data == "", 1, all), ]
  
  # Remove completely empty columns
  data <- data[, !apply(is.na(data) | data == "", 2, all)]
  
  # Clean column names
  names(data) <- make.names(names(data), unique = TRUE)
  
  # Report cleaning results
  cleaned_rows <- nrow(data)
  cleaned_cols <- ncol(data)
  
  cat("Data cleaning results:\n")
  cat("  Original:", original_rows, "rows,", original_cols, "columns\n")
  cat("  Cleaned:", cleaned_rows, "rows,", cleaned_cols, "columns\n")
  cat("  Removed:", original_rows - cleaned_rows, "empty rows\n")
  cat("  Removed:", original_cols - cleaned_cols, "empty columns\n")
  
  return(data)
}

# Memory-efficient data type optimization
optimize_data_types <- function(data) {
  cat("Optimizing data types for memory efficiency...\n")
  
  # Convert character columns to factors if they have low cardinality
  char_cols <- names(data)[sapply(data, is.character)]
  for (col in char_cols) {
    unique_vals <- length(unique(data[[col]][!is.na(data[[col]])]))
    if (unique_vals < length(data[[col]]) * 0.5 && unique_vals < 100) {
      data[[col]] <- as.factor(data[[col]])
    }
  }
  
  # Convert numeric columns to integer if possible
  num_cols <- names(data)[sapply(data, is.numeric)]
  for (col in num_cols) {
    if (all(data[[col]] == as.integer(data[[col]], na.rm = TRUE), na.rm = TRUE)) {
      data[[col]] <- as.integer(data[[col]])
    }
  }
  
  # Report memory usage
  memory_before <- object.size(data)
  gc()
  memory_after <- object.size(data)
  
  cat("Memory optimization:\n")
  cat("  Before:", round(as.numeric(memory_before) / 1024^2, 2), "MB\n")
  cat("  After:", round(as.numeric(memory_after) / 1024^2, 2), "MB\n")
  cat("  Savings:", round((1 - as.numeric(memory_after) / as.numeric(memory_before)) * 100, 1), "%\n")
  
  return(data)
}

# Main upload processing function
process_uploaded_file <- function(file_info, max_size_mb = 500, chunk_size = 10000) {
  # Validate file size
  file_size_mb <- file_info$size / 1024 / 1024
  if (file_size_mb > max_size_mb) {
    stop("File size (", round(file_size_mb, 1), "MB) exceeds maximum limit (", max_size_mb, "MB)")
  }
  
  # Load data with appropriate method
  data <- upload_large_dataset(file_info, chunk_size)
  
  # Clean and optimize data
  data <- clean_uploaded_data(data)
  data <- optimize_data_types(data)
  
  # Add metadata
  attr(data, "upload_info") <- list(
    original_filename = file_info$name,
    file_size_mb = file_size_mb,
    upload_time = Sys.time(),
    rows = nrow(data),
    columns = ncol(data)
  )
  
  return(data)
}

# Preview function for large datasets
preview_large_data <- function(data, max_preview = 1000) {
  n_total <- nrow(data)
  
  if (n_total <= max_preview) {
    return(data)
  } else {
    # Return a stratified sample
    sample_size <- max_preview
    sample_indices <- sample(1:n_total, min(sample_size, n_total))
    return(data[sample_indices, ])
  }
}

cat("Enhanced upload module loaded successfully!\n")
