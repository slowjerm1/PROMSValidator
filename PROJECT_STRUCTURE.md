# PROMsValidator Project Structure



## 📁 Physical File Structure

```
PROMsValidator/
├── 📄 Package Configuration
│   ├── DESCRIPTION              # Package metadata
│   ├── NAMESPACE                # Export declarations
│   ├── README.md                # Package documentation
│   └── LICENSE                  # License file
│
├── 📁 R/ (Core Functions)
│   ├── validate.R               # Main validation engine
│   ├── load_complex_rules.R     # Rule loading & schema validation
│   └── utils.R                  # Utility functions
│
├── 📁 inst/rules/ (Validation Rules)
│   ├── eq5d_rules.yml          # 30 EQ-5D validation rules
│   ├── phq9_rules.yml          # 29 PHQ-9 validation rules
│   └── oks_rules.yml           # 31 OKS validation rules
│
├── 📁 tests/ (Test Suite)
│   ├── testthat/
│   │   ├── test-improved-validation.R        # Schema validation tests
│   │   ├── test-validation-integration.R     # Full workflow tests
│   │   ├── test-validation-system.R          # Comprehensive tests
│   │   ├── test-quick-validation.R           # Data quality tests
│   │   ├── test-clean-validation.R           # Clean validation tests
│   │   ├── test-load-rules.R                 # Rule loading tests
│   │   ├── test-validation-improvements-demo.R # Demo script
│   │   ├── test-load_rules.R                 # Unit tests
│   │   └── test-validate.R                   # Validation engine tests
│   ├── testthat.R            # Test runner
│   ├── run_all_tests.R       # Comprehensive test runner
│   └── README.md              # Test documentation
│
├── 📁 man/ (Documentation)
│   ├── load_rules.Rd          # Function documentation
│   ├── validate_proms_data.Rd # Function documentation
│   └── [other .Rd files]      # Auto-generated docs
│
├── 📁 dashboard/ (Data & Examples)
│   └── data/
│       └── synthetic_data_dirty.csv  # 12,502 test records
│
├── 📄 Development Scripts
│   ├── check_rules.R           # Rule validation script
│   ├── VALIDATION_IMPROVEMENTS.md  # Improvement documentation
│   ├── VALIDATION_SYSTEM_SUMMARY.md # System overview
│   └── PROJECT_STRUCTURE.md    # This file
│
└── 📁 .windsurf/ (Workflows)
    └── workflows/              # Development workflows
```

## 🔧 Component Details

### Public Interface Functions

| Function | Purpose | Parameters | Returns |
|----------|---------|------------|---------|
| `validate_proms_data()` | Main validation engine | data, instruments, rule_repository, return_type | validation results |
| `load_rules()` | Load & validate rules | rule_path, instruments | rules tibble |
| `check_rules()` | Validate rule files | none | validation summary |

### Internal Modules

#### Rule Management Module
- **Location**: `R/load_complex_rules.R`
- **Functions**:
  - `load_rules()` - Main rule loading with schema validation
  - `validate_rule()` - Individual rule validation
  - Required field checking
  - Data elements validation

#### Validation Engine Module  
- **Location**: `R/validate.R`
- **Functions**:
  - `validate_proms_data()` - Main validation function
  - Category-based processing (syntactic → range → logical → temporal)
  - Scalar recycling for rule results
  - Violation aggregation and reporting

#### Utility Functions
- **Location**: `R/utils.R` and inline
- **Functions**:
  - Column requirement checking
  - Safe expression evaluation
  - Result formatting
  - Error handling

### Data Flow Architecture

```
1. Rule Loading Phase
   YAML Files → load_rules() → Schema Validation → Rules Tibble

2. Validation Phase  
   Data + Rules → validate_proms_data() → Category Processing → Violation Detection

3. Reporting Phase
   Violations → Result Aggregation → Summary Statistics → Export Formats
```

## 📊 Key Features

### Rule Schema Validation
- Required field checking
- Data elements structure validation
- Enabled flag verification
- Graceful handling of invalid rules

### Category-Based Processing
- Syntactic rules (column existence, data types)
- Range rules (value boundaries)
- Logical rules (clinical consistency)
- Temporal rules (time-based validation)

### Robust Error Handling
- Scalar result recycling
- Graceful rule skipping
- Comprehensive warning messages
- Detailed violation reporting

## 🎯 Validation Coverage

| Instrument | Rules | Categories | Test Records |
|-------------|-------|------------|--------------|
| EQ-5D | 30 | syntactic, range, logical, temporal | 12,502 |
| PHQ-9 | 29 | syntactic, range, logical, temporal | 12,502 |
| OKS | 31 | syntactic, range, logical, temporal | 12,502 |
| **Total** | **90** | **4 categories** | **12,502** |

## ✅ Quality Assurance

### Test Coverage
- **Unit Tests**: Function-level testing
- **Integration Tests**: Full workflow testing
- **Schema Tests**: Rule validation testing
- **Data Quality Tests**: Synthetic data validation

### Documentation
- **Roxygen2**: Function documentation
- **README**: Package overview
- **Test Documentation**: Comprehensive test guides
- **Improvement Docs**: Change tracking

### Development Standards
- **testthat**: Automated testing framework
- **NAMESPACE**: Proper export management
- **DESCRIPTION**: Package metadata
- **Git Ready**: Version control structure

## 🚀 Production Readiness

The PROMsValidator package is structured as a professional R package with:
- ✅ Complete validation workflow
- ✅ Robust error handling
- ✅ Comprehensive test suite
- ✅ Professional documentation
- ✅ Extensible architecture
- ✅ Research-grade quality
