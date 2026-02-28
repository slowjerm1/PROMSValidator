# Project Structure Alignment Summary

## Changes Made to Follow Project Conventions

### 1. Test Files
- **Moved from**: `dashboard/tests/` 
- **Moved to**: `tests/` (root directory)
- **Naming convention**: `test-<purpose>.R`
- **Files updated**:
  - `test_accuracy.R` → `tests/test-accuracy.R`
  - `test_performance.R` → `tests/test-performance.R`
  - `check_clean_record.R` → `tests/test-check-clean-record.R`
  - `check_data.R` → `tests/test-check-data.R`
  - `investigate_precision.R` → `tests/test-investigate-precision.R`

### 2. Data Generation Scripts
- **Location**: `dashboard/data/` (kept as is - data belongs with dashboard)
- **Naming convention**: `generate_<purpose>.R`
- **Files kept**:
  - `generate_full_synthetic_data.R` (main data generation)
- **Files removed**:
  - `generate_synthetic_with_errors.R`
  - `generate_test_data.R`
  - `generate_test_data_fixed.R`

### 3. Root Level Scripts
- **Naming convention**: `<purpose>.R` or `generate_<purpose>.R`
- **Files**:
  - `generate_mock_performance.R` (existing)
  - `generate_figure_4_13.R` (created)

### 4. Path Updates
All test files now use correct paths relative to root directory:
- Data paths: `dashboard/data/synthetic_data_dirty.rds`
- Ground truth: `dashboard/data/ground_truth.rds`

### 5. Directory Structure After Changes
```
PROMsValidator/
├── tests/                    # All test files (following project convention)
│   ├── test-accuracy.R
│   ├── test-performance.R
│   ├── test-check-clean-record.R
│   ├── test-check-data.R
│   └── test-investigate-precision.R
├── dashboard/
│   └── data/
│       ├── generate_full_synthetic_data.R
│       ├── synthetic_data_dirty.rds
│       └── ground_truth.rds
├── generate_mock_performance.R
└── generate_figure_4_13.R
```

## How to Test Now

### From Root Directory:
```bash
# Accuracy test
R --silent -e "source('tests/test-accuracy.R')"

# Performance test  
R --silent -e "source('tests/test-performance.R')"

# Generate Figure 4.13
R --silent -e "source('generate_figure_4_13.R')"

# Generate mock performance data
R --silent -e "source('generate_mock_performance.R')"
```

### From Dashboard Directory:
```bash
# Run dashboard
cd dashboard
R --silent -e "source('app.R')"
```

All paths are now consistent with the project structure and naming conventions.
