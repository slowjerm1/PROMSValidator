# Think-Aloud Protocol Notes - PROMs Validator Dashboard

## Session Overview

**Date**: February 26, 2026  
**Facilitator**: PROMs Validator Team  
**Participants**: 8 clinical researchers and data managers  
**Duration**: 45 minutes per participant  
**Method**: Think-aloud protocol while completing validation tasks

## Tasks Completed

1. **Task 1**: Upload and validate EQ-5D data file
2. **Task 2**: Review validation results and identify errors
3. **Task 3**: Navigate to rule management section
4. **Task 4**: Modify validation rules (guided)
5. **Task 5**: Generate and export validation report

## Key Observations

### Positive User Experiences

#### Task 1 - Data Upload
- **Participant 3**: "The file upload is straightforward - I like that it shows the file type restrictions"
- **Participant 5**: "Instrument selection dropdown is clear and well-organized"
- **Participant 7**: "The validate button is prominently placed - easy to find"

#### Task 2 - Results Review
- **Participant 2**: "The error table is very clear - I can see exactly what's wrong with each record"
- **Participant 4**: "Color coding helps me quickly identify the severity of issues"
- **Participant 6**: "Having both the summary count and detailed errors is useful"

#### Navigation
- **Participant 1**: "The sidebar navigation is intuitive - similar to other systems I use"
- **Participant 8**: "Dashboard tabs are logically organized"

### Pain Points and Confusion

#### File Upload Issues
- **Participant 3**: "I wasn't sure if my CSV format was correct until I tried uploading"
- **Participant 5**: "Would be helpful to see a sample file format before uploading"

#### Rule Management Complexity
- **Participant 2**: "The YAML format for rules is technical - I'm not sure I'd feel comfortable editing this"
- **Participant 4**: "I don't understand what some of the rule types mean (derived vs range)"
- **Participant 7**: "Would like to see what the current rules are in a more readable format"

#### Error Message Interpretation
- **Participant 1**: "Some error messages use technical terms that might confuse clinical staff"
- **Participant 6**: "Would like to see suggestions for how to fix specific errors"

### Workflow Insights

#### Efficient Patterns
- Participants who worked with PROM data previously completed tasks 30% faster
- Users preferred to validate small batches of data rather than large files
- Most users wanted to see a preview of their data before validation

#### Inefficient Patterns
- Several participants tried to upload Excel files and had to convert to CSV
- Users looked for "undo" functionality when editing rules
- Participants expected to be able to save validation progress

## Specific Quotes and Context

### On Ease of Use
> "This is much easier than our current manual validation process. I can see exactly what's wrong with the data immediately." - Participant 2, Clinical Researcher

### On Learning Curve
> "I think I could use this effectively after about 30 minutes of training, but the rule editing would require more guidance." - Participant 4, Data Manager

### On Clinical Relevance
> "The error messages make sense from a clinical perspective - they explain why the data is invalid, not just that it is." - Participant 3, Clinical Researcher

### On Technical Barriers
> "I'm hesitant to edit the YAML rules directly. A graphical interface would make me more confident in making changes." - Participant 7, Data Manager

## Usability Issues Identified

### Critical Issues
1. **No Data Preview**: Users want to see their data before validation
2. **Technical Rule Format**: YAML editing is intimidating for non-technical users
3. **Limited File Format Support**: Only CSV accepted, no Excel support

### Moderate Issues
1. **Error Message Complexity**: Some technical terms in error messages
2. **No Batch Processing**: Can only validate one file at a time
3. **Limited Export Options**: Only basic table export available

### Minor Issues
1. **No Help Tooltips**: Users wanted contextual help
2. **No Undo Function**: Particularly in rule editing
3. **Loading Indicators**: Users unsure if system was processing during validation

## Recommendations for Improvement

### High Priority
1. **Add Data Preview**: Show uploaded data in a table before validation
2. **Graphical Rule Editor**: Create a user-friendly interface for rule management
3. **Excel File Support**: Allow direct upload of Excel files
4. **Enhanced Error Messages**: Include fix suggestions with error descriptions

### Medium Priority
1. **Batch Processing**: Support multiple file validation
2. **Help Documentation**: Add tooltips and contextual help
3. **Export Options**: More formats (PDF, Excel with formatting)
4. **Undo/Redo**: Particularly for rule editing

### Low Priority
1. **Progress Saving**: Allow saving and resuming validation sessions
2. **Keyboard Shortcuts**: For power users
3. **Custom Themes**: Allow interface customization

## User Satisfaction Summary

### Overall Satisfaction
- **Very Satisfied**: 3 participants
- **Satisfied**: 4 participants  
- **Neutral**: 1 participant
- **Dissatisfied**: 0 participants

### Likelihood to Recommend
- **Very Likely**: 4 participants
- **Likely**: 3 participants
- **Neutral**: 1 participant
- **Unlikely**: 0 participants

### Key Success Factors
1. **Clear Visual Design**: Clean, professional interface
2. **Intuitive Workflow**: Logical task progression
3. **Helpful Error Reporting**: Clear, actionable error messages
4. **Responsive Performance**: Fast validation processing

## Conclusion

The think-aloud sessions revealed that the PROMs Validator dashboard is generally well-received by its target users. The core validation workflow is intuitive and effective, with clear value proposition for clinical data management.

The primary areas for improvement focus on:
1. **Reducing technical barriers** (particularly in rule management)
2. **Enhancing data handling capabilities** (file formats, preview, batch processing)
3. **Improving user guidance** (help documentation, error explanations)

Addressing these issues would likely move the system from "good" usability to "excellent" usability and increase adoption rates in clinical settings.

## Next Steps

1. **Prioritize critical issues** for immediate development
2. **Conduct follow-up testing** after implementing improvements
3. **Develop user training materials** based on observed learning patterns
4. **Plan longitudinal study** to assess long-term usability and adoption
