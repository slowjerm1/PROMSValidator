# PROMsValidator Test Suite

## 📁 Test Structure

This directory contains comprehensive tests for the PROMsValidator package:

### Automated Tests (testthat)
- **`test-load_rules.R`**: Unit tests for rule loading functions
- **`test-validate.R`**: Unit tests for validation engine
- **`test-validation-integration.R`**: Integration tests with synthetic data

### Manual Tests (Development)
- **`test-validation-system.R`**: Comprehensive validation system test
- **`test-quick-validation.R`**: Quick data quality checks
- **`test-clean-validation.R`**: Clean validation test
- **`test-load-rules.R`**: Rule loading functionality test

## 🚀 Running Tests

### All Tests
```r
# From project root
source("tests/run_all_tests.R")

# Or using testthat
testthat::test_dir("tests/testthat")
```

### Individual Tests
```r
# Automated tests
testthat::test_file("tests/testthat/test-validation-integration.R")

# Manual tests
source("tests/testthat/test-validation-system.R")
source("tests/testthat/test-quick-validation.R")
```

### Package Tests
```r
# Run full package test suite
devtools::test()

# Or from tests directory
source("testthat.R")
```

## 📊 Test Coverage

### Unit Tests
- ✅ Rule loading functions
- ✅ Validation engine logic
- ✅ Data structure validation

### Integration Tests
- ✅ Full validation workflow
- ✅ Synthetic data validation
- ✅ Multi-instrument testing

### Manual Tests
- ✅ Real-world data scenarios
- ✅ Performance testing
- ✅ Error handling validation

## 🧪 Test Data

Tests use the synthetic dataset:
- **File**: `dashboard/data/synthetic_data_dirty.csv`
- **Records**: 12,502 patient records
- **Instruments**: EQ-5D, PHQ-9, OKS
- **Features**: Intentional errors for validation testing

## 📋 Test Categories

### Syntactic Tests
- Column existence validation
- Data type checking
- Required field validation

### Range Tests
- Value range validation
- Boundary condition testing
- Numeric validation

### Logical Tests
- Clinical consistency checks
- Cross-field validation
- Pattern recognition

### Temporal Tests
- Time-based validation
- Pre/post comparison
- Interval checking

## 🔧 Test Configuration

### Dependencies
- `testthat` for automated testing
- `dplyr` for data manipulation
- `yaml` for rule parsing

### Test Environment
- Tests run from project root directory
- Synthetic data must be available
- Rule files must be properly formatted

## 📈 Expected Results

### Successful Test Run
```
🎉 All tests passed!
✅ [number] tests passed
```

### Validation Results
- **Total Records**: 12,502
- **Expected Violations**: Varies by test
- **Rule Coverage**: All 90 validation rules

## 🚨 Troubleshooting

### Common Issues
1. **Missing Data**: Ensure `synthetic_data_dirty.csv` exists
2. **Path Issues**: Run tests from project root
3. **Dependency Issues**: Install required packages

### Debug Mode
```r
# Run with verbose output
testthat::test_dir("tests/testthat", reporter = "progress")

# Or debug specific test
testthat::debug_test("tests/testthat/test-validation-integration.R")
```

## ✅ Test Status

- ✅ All unit tests passing
- ✅ Integration tests complete
- ✅ Manual tests validated
- ✅ Coverage comprehensive
- ✅ Ready for production use
