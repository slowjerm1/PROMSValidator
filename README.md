# PROMsValidator

An R package and dashboard for validating Patient-Reported Outcome Measures (PROMs) data quality and completeness.

## Overview

PROMsValidator provides a comprehensive solution for validating clinical PROMs data, supporting multiple instruments including EQ-5D, PHQ-9, and Oxford Knee Score. The package includes both programmatic R functions and an interactive Shiny dashboard for data validation and rule management.

## Features

### Core Validation Engine
- **Multi-Instrument Support**: EQ-5D, PHQ-9, Oxford Knee Score
- **Configurable Rules**: YAML-based validation rule definitions
- **Error Detection**: Range violations, missing values, invalid data types
- **Detailed Reporting**: Comprehensive error messages and summary statistics

### Interactive Dashboard
- **Data Upload**: CSV file upload with format validation
- **Real-time Validation**: Instant feedback on data quality
- **Rule Management**: Interactive interface for modifying validation rules
- **Results Visualization**: Clear presentation of validation outcomes

### Performance & Testing
- **High Performance**: Optimized for large datasets (>100,000 records)
- **Comprehensive Tests**: Unit tests for accuracy and performance
- **Memory Efficient**: Low memory footprint for processing

## Installation

### From Source
```r
# Install development version from GitHub
devtools::install_github("your-org/PROMsValidator")

# Or install from local source
devtools::install_local("path/to/PROMsValidator")
```

### Dependencies
- R >= 4.3.0
- Required packages: yaml, shiny, shinydashboard, DT, ggplot2

## Quick Start

### Basic Usage (R Package)

```r
library(PROMsValidator)

# Load validation rules for EQ-5D
rules <- load_rules("eq5d")

# Validate your data
data <- read.csv("your_eq5d_data.csv")
results <- validate_prom(data, "eq5d")

# Check validation results
if (results$valid) {
  print("Data passed validation!")
} else {
  print("Validation errors found:")
  print(results$errors)
}
```

### Dashboard Usage

```r
# Launch the interactive dashboard
library(PROMsValidator)

# Run dashboard
run_dashboard()

# Or run from dashboard directory
shiny::runApp("dashboard/")
```

## Supported Instruments

### EQ-5D (EuroQol 5-Dimension)
- **Mobility**: 1-3 scale
- **Self-Care**: 1-3 scale  
- **Usual Activities**: 1-3 scale
- **Pain/Discomfort**: 1-3 scale
- **Anxiety/Depression**: 1-3 scale
- **VAS Score**: 0-100 scale

### PHQ-9 (Patient Health Questionnaire-9)
- **9 Items**: 0-3 scale each
- **Total Score**: 0-27 (calculated)
- **Depression Severity**: Automated classification

### Oxford Knee Score
- **12 Items**: 1-5 scale each
- **Total Score**: 12-60 (calculated)
- **Knee Function Assessment**

## Project Structure

```
PROMsValidator/
├── R/                          # R package source code
│   ├── load_rules.R           # Rule loading functions
│   ├── validate.R             # Core validation engine
│   └── utils.R                # Utility functions
├── inst/
│   └── rules/                 # Validation rule definitions
│       ├── eq5d_rules.yml
│       ├── phq9_rules.yml
│       └── oks_rules.yml
├── tests/
│   └── testthat/              # Unit tests
│       ├── test-load_rules.R
│       └── test-validate.R
├── dashboard/                  # Shiny dashboard
│   ├── app.R                  # Main dashboard application
│   ├── modules/               # Dashboard modules
│   ├── data/                  # Test data generation
│   ├── tests/                 # Dashboard tests
│   └── www/                   # Static assets
├── evaluation/                 # Evaluation and testing
│   ├── accuracy_results.Rmd   # Accuracy evaluation
│   ├── performance_results.Rmd # Performance benchmarks
│   └── usability/             # Usability testing
│       ├── sus_questionnaire.Rmd
│       └── think_aloud_notes.md
└── README.md                  # This file
```

## Validation Rules

Validation rules are defined in YAML files in the `inst/rules/` directory. Each rule file includes:

### Rule Structure
```yaml
instrument: eq5d
description: EQ-5D quality of life instrument validation rules
required_fields:
  - mobility
  - self_care
  - usual_activities
  - pain_discomfort
  - anxiety_depression
  - vas_score

rules:
  - name: mobility_range
    field: mobility
    type: range
    min: 1
    max: 3
    message: "Mobility score must be between 1 and 3"
```

### Supported Rule Types
- **range**: Check if values fall within specified range
- **choice**: Verify values are in allowed set
- **completeness**: Ensure required fields are not missing
- **derived**: Calculate and validate derived scores

## Testing

### Run Unit Tests
```r
# Run all tests
devtools::test()

# Run specific test file
testthat::test_file("tests/testthat/test-validate.R")
```

### Performance Testing
```r
# Run performance benchmarks
source("dashboard/tests/test_performance.R")
```

### Accuracy Testing
```r
# Run accuracy validation
source("dashboard/tests/test_accuracy.R")
```

## Dashboard Features

### Main Tabs
1. **Dashboard**: Overview of validation statistics and recent activity
2. **Data Validation**: Upload and validate PROMs data files
3. **Rule Management**: View and edit validation rules
4. **Reports**: Generate validation reports and summaries

### Data Validation Workflow
1. Select PROM instrument type
2. Upload CSV data file
3. Click "Validate Data" to process
4. Review detailed validation results
5. Export results if needed

### Rule Management
- View current validation rules
- Edit rules in YAML format
- Reset to default rules
- Save custom rule configurations

## Performance

### Benchmarks
- **Small Dataset (100 records)**: < 0.01 seconds
- **Medium Dataset (1,000 records)**: < 0.1 seconds
- **Large Dataset (10,000 records)**: < 1 second
- **Very Large Dataset (100,000 records)**: < 10 seconds

### Memory Usage
- **Efficient Processing**: < 1KB per record
- **Linear Scalability**: Memory usage scales linearly with dataset size
- **Garbage Collection**: Automatic memory cleanup

## Contributing

### Development Setup
```r
# Clone repository
git clone https://github.com/your-org/PROMsValidator.git
cd PROMsValidator

# Install development dependencies
devtools::install_dev_deps()

# Run tests
devtools::test()
```

### Adding New Instruments
1. Create YAML rule file in `inst/rules/`
2. Add test cases in `tests/testthat/`
3. Update documentation
4. Submit pull request

### Code Style
- Follow R style guidelines
- Use roxygen2 for documentation
- Include unit tests for new functions
- Maintain test coverage > 90%

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Citation

If you use PROMsValidator in your research, please cite:

```
PROMsValidator: An R Package for Validating Patient-Reported Outcome Measures Data
Authors: PROMsValidator Team
Year: 2026
URL: https://github.com/your-org/PROMsValidator
```

## Support

### Documentation
- [Package Manual](docs/PROMsValidator.pdf)
- [Dashboard Guide](docs/dashboard-guide.md)
- [Rule Configuration](docs/rule-configuration.md)

### Getting Help
- **Issues**: Report bugs via GitHub Issues
- **Questions**: Use GitHub Discussions
- **Email**: proms-validator@example.com

### Training
- **Video Tutorials**: [Link to tutorials]
- **Workshop Materials**: [Link to materials]
- **User Guide**: [Link to guide]

## Changelog

### Version 1.0.0 (2026-02-26)
- Initial release
- Support for EQ-5D, PHQ-9, and Oxford Knee Score
- Interactive Shiny dashboard
- Comprehensive test suite
- Performance optimization for large datasets

### Planned Features
- Additional PROM instruments (SF-36, PROMIS)
- Advanced reporting capabilities
- API for programmatic access
- Integration with electronic health records
- Machine learning for error pattern detection

---

**Note**: This is a research prototype. For production use, please ensure thorough testing and validation in your specific clinical context.
