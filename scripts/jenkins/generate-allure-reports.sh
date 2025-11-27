#!/bin/bash
#
# Jenkins Pipeline - Generate Allure Reports Script
# Generates comprehensive Allure HTML reports with Jenkins integration
#

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Configuration
ALLURE_RESULTS_DIR="allure-results"
ALLURE_REPORT_DIR="allure-report"
WORKSPACE_TOOLS="${WORKSPACE:-$(pwd)}/jenkins-tools"

# Main function
main() {
    log_info "Generating comprehensive Allure reports..."
    
    # Check if allure-results exist
    if ! check_allure_results_exist; then
        log_warn "No allure-results found, skipping report generation"
        exit 0
    fi
    
    # Debug allure-results
    debug_allure_results
    
    # Count and validate results
    local results_count
    results_count=$(count_allure_results)
    
    if [ "$results_count" -eq 0 ]; then
        log_warn "No Allure test result files found"
        create_sample_results
        return
    fi
    
    log_success "Found $results_count test result files"
    
    # Generate HTML report
    generate_html_report
    
    log_success "Allure report generation completed"
}

# Function to check if allure-results exist
check_allure_results_exist() {
    if [ -d "$ALLURE_RESULTS_DIR" ]; then
        return 0
    else
        return 1
    fi
}

# Function to debug allure-results
debug_allure_results() {
    log_info "Checking allure-results directory..."
    
    if [ -d "$ALLURE_RESULTS_DIR" ]; then
        log_success "allure-results directory exists"
        
        # Show directory contents
        log_info "Directory contents:"
        ls -la "$ALLURE_RESULTS_DIR/" 2>/dev/null || log_warn "Directory is empty or inaccessible"
        
        # File count breakdown
        local json_count xml_count total_count
        json_count=$(find "$ALLURE_RESULTS_DIR" -name '*.json' 2>/dev/null | wc -l)
        xml_count=$(find "$ALLURE_RESULTS_DIR" -name '*.xml' 2>/dev/null | wc -l)
        total_count=$(find "$ALLURE_RESULTS_DIR" -type f 2>/dev/null | wc -l)
        
        log_info "File count breakdown:"
        log_info "  JSON files: $json_count"
        log_info "  XML files: $xml_count"
        log_info "  All files: $total_count"
        
        # Show sample files if they exist
        if [ "$total_count" -gt 0 ]; then
            log_info "Sample files:"
            find "$ALLURE_RESULTS_DIR" -type f 2>/dev/null | head -3 | while read -r file; do
                local size
                size=$(wc -c < "$file" 2>/dev/null || echo "unknown")
                log_info "  $file ($size bytes)"
            done
        fi
    else
        log_error "allure-results directory does not exist!"
        log_info "Current directory contents:"
        ls -la
        return 1
    fi
}

# Function to count allure results
count_allure_results() {
    find "$ALLURE_RESULTS_DIR" -name '*.json' -o -name '*.xml' 2>/dev/null | wc -l
}

# Function to generate HTML report
generate_html_report() {
    log_info "Generating Allure HTML report..."
    
    # Determine Allure CLI path
    local allure_bin
    allure_bin=$(find_allure_cli)
    
    if [ -z "$allure_bin" ]; then
        log_error "No Allure CLI available for HTML report generation"
        return 1
    fi
    
    log_info "Using Allure CLI: $allure_bin"
    
    # Generate HTML report
    generate_report_with_cli "$allure_bin"
    
    # Verify and enhance report
    verify_report_generation
    
    log_success "Allure HTML report generation completed"
}

# Function to find Allure CLI
find_allure_cli() {
    # Check environment variable first
    if [ -n "${ALLURE_BIN:-}" ] && [ -f "$ALLURE_BIN" ]; then
        echo "$ALLURE_BIN"
        return
    fi
    
    # Check workspace installation
    local workspace_allure
    workspace_allure=$(find "$WORKSPACE_TOOLS" -name "allure" -type f 2>/dev/null | head -1)
    if [ -n "$workspace_allure" ] && [ -x "$workspace_allure" ]; then
        echo "$workspace_allure"
        return
    fi
    
    # Check system installation
    if command -v allure >/dev/null 2>&1; then
        echo "allure"
        return
    fi
    
    # No Allure CLI found
    echo ""
}

# Function to generate report with CLI
generate_report_with_cli() {
    local allure_bin="$1"
    
    log_info "Generating HTML report with: $allure_bin"
    
    # Clean previous reports
    rm -rf "$ALLURE_REPORT_DIR"
    
    # Generate new report
    if "$allure_bin" generate "$ALLURE_RESULTS_DIR" --output "$ALLURE_REPORT_DIR" --clean; then
        log_success "Allure HTML report generated successfully"
    else
        log_error "Allure HTML report generation failed"
        return 1
    fi
}

# Function to verify report generation
verify_report_generation() {
    if [ -d "$ALLURE_REPORT_DIR" ] && [ -f "$ALLURE_REPORT_DIR/index.html" ]; then
        log_success "Allure HTML report verification passed"
        
        # Create detailed summary
        create_report_summary
        
        # Create Jenkins wrapper
        create_jenkins_wrapper
        
    else
        log_error "Allure HTML report verification failed"
        log_info "Directory contents after generation attempt:"
        ls -la || true
        return 1
    fi
}

# Function to create report summary
create_report_summary() {
    log_info "Creating report summary..."
    
    # Report size
    local report_size
    report_size=$(du -sh "$ALLURE_REPORT_DIR" 2>/dev/null | cut -f1 || echo "unknown")
    log_info "Report size: $report_size"
    
    # Index file size
    local index_size
    index_size=$(wc -c < "$ALLURE_REPORT_DIR/index.html" 2>/dev/null || echo "unknown")
    log_info "index.html size: $index_size bytes"
    
    # Verify essential files exist
    if [ -d "$ALLURE_REPORT_DIR/data" ]; then
        log_success "Data directory exists"
        log_info "Data directory contents (first 5):"
        ls -la "$ALLURE_REPORT_DIR/data/" 2>/dev/null | head -5 || true
    fi
    
    # Check for JavaScript and CSS files
    local js_count css_count
    js_count=$(find "$ALLURE_REPORT_DIR" -name "*.js" 2>/dev/null | wc -l)
    css_count=$(find "$ALLURE_REPORT_DIR" -name "*.css" 2>/dev/null | wc -l)
    log_info "Found $js_count JS files and $css_count CSS files"
}

# Function to create Jenkins wrapper
create_jenkins_wrapper() {
    log_info "Creating Jenkins CSP-compliant report wrapper..."
    
    cat > "$ALLURE_REPORT_DIR/jenkins-wrapper.html" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Allure Report</title>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        body { 
            margin: 0; 
            padding: 20px; 
            font-family: Arial, sans-serif; 
            background-color: #f5f5f5;
        }
        .container { 
            max-width: 1200px; 
            margin: 0 auto; 
            background: white; 
            padding: 30px; 
            border-radius: 8px; 
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 { 
            color: #333; 
            border-bottom: 2px solid #007bff; 
            padding-bottom: 10px;
        }
        .report-link { 
            display: inline-block; 
            background: #007bff; 
            color: white; 
            padding: 12px 24px; 
            text-decoration: none; 
            border-radius: 4px; 
            margin: 10px 0; 
            font-weight: bold;
        }
        .report-link:hover { 
            background: #0056b3; 
        }
        .description { 
            color: #666; 
            margin: 20px 0; 
            line-height: 1.6;
        }
        .info { 
            background: #e7f3ff; 
            border-left: 4px solid #007bff; 
            padding: 15px; 
            margin: 15px 0;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>📊 Allure Test Report</h1>
        <div class="description">
            This report contains comprehensive test results including API tests and performance metrics. 
            Click the link below to view the full interactive report.
        </div>
        
        <div class="info">
            <strong>📅 Generated:</strong> $(date '+%Y-%m-%d %H:%M:%S')<br>
            <strong>🏗️ Build:</strong> ${BUILD_NUMBER:-"Unknown"}<br>
            <strong>🌿 Branch:</strong> ${GIT_BRANCH:-"Unknown"}
        </div>
        
        <a href="index.html" class="report-link">🔍 View Full Allure Report</a>
        
        <h3>📋 Report Contents</h3>
        <ul>
            <li>Test execution results with pass/fail status</li>
            <li>Detailed test steps and attachments</li>
            <li>Performance metrics and timings</li>
            <li>Historical trends and statistics</li>
            <li>Test categorization by features and epics</li>
        </ul>
        
        <h3>🔗 Access Methods</h3>
        <ol>
            <li><strong>Interactive Report:</strong> Click the button above</li>
            <li><strong>Jenkins Plugin:</strong> Navigate to build → 'Allure Report' tab</li>
            <li><strong>Build Artifacts:</strong> Download from Jenkins artifacts</li>
        </ol>
    </div>
</body>
</html>
EOF
    
    log_success "Jenkins wrapper created at $ALLURE_REPORT_DIR/jenkins-wrapper.html"
}

# Function to create sample results for demonstration
create_sample_results() {
    log_info "Creating sample allure results for demonstration..."
    
    # Activate virtual environment for diagnostics
    if [ -f ".venv/bin/activate" ]; then
        source .venv/bin/activate
        
        # Check allure-pytest installation
        log_info "Checking allure-pytest installation..."
        if pip list | grep -q allure; then
            log_success "Allure packages found in pip list"
        else
            log_warn "Allure packages not found in pip list"
        fi
        
        # Check pytest plugins
        if command -v pytest >/dev/null 2>&1; then
            log_info "Pytest version: $(pytest --version 2>&1)"
            if pytest --markers 2>/dev/null | grep -q allure; then
                log_success "Allure markers found in pytest"
            else
                log_warn "Allure markers not found in pytest"
            fi
        fi
        
        # Check pytest.ini
        if [ -f "pytest.ini" ]; then
            log_info "pytest.ini contents:"
            cat pytest.ini
        else
            log_info "pytest.ini not found"
        fi
    fi
    
    # Create minimal sample allure results
    mkdir -p "$ALLURE_RESULTS_DIR"
    
    # Create a sample test result
    cat > "$ALLURE_RESULTS_DIR/sample-result.json" << EOF
{
  "uuid": "sample-test-uuid",
  "name": "Sample API Test",
  "fullName": "tests.sample.test_api",
  "status": "passed",
  "statusDetails": {
    "known": false,
    "muted": false,
    "flaky": false
  },
  "stage": "finished",
  "start": $(date +%s)000,
  "stop": $(date +%s)000,
  "labels": [
    {
      "name": "suite",
      "value": "API Tests"
    },
    {
      "name": "feature", 
      "value": "User Service"
    }
  ]
}
EOF
    
    # Create test suite info
    cat > "$ALLURE_RESULTS_DIR/suites.json" << 'EOF'
{
  "uuid": "suite-uuid",
  "name": "API Test Suite",
  "children": ["sample-test-uuid"]
}
EOF
    
    log_success "Sample allure results created"
    ls -la "$ALLURE_RESULTS_DIR/"
}

# Function to display usage information
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Jenkins Pipeline - Generate Allure Reports Script"
    echo "Generates comprehensive Allure HTML reports with Jenkins integration"
    echo ""
    echo "Options:"
    echo "  -h, --help              Show this help message"
    echo "  --results-dir DIR       Set allure results directory (default: $ALLURE_RESULTS_DIR)"
    echo "  --report-dir DIR        Set allure report directory (default: $ALLURE_REPORT_DIR)"
    echo "  --force                 Force report generation even if no results"
    echo "  --sample-only           Create only sample results for testing"
    echo ""
    echo "Environment variables:"
    echo "  ALLURE_BIN              Path to Allure CLI binary"
    echo "  WORKSPACE               Jenkins workspace directory"
    echo "  BUILD_NUMBER            Jenkins build number"
    echo "  GIT_BRANCH              Git branch name"
    echo ""
    echo "Generated artifacts:"
    echo "  - $ALLURE_REPORT_DIR/index.html (main report)"
    echo "  - $ALLURE_REPORT_DIR/jenkins-wrapper.html (CSP-compliant wrapper)"
    echo "  - $ALLURE_REPORT_DIR/data/ (report data)"
    echo ""
}

# Handle command line arguments
FORCE=false
SAMPLE_ONLY=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        --results-dir)
            ALLURE_RESULTS_DIR="$2"
            shift 2
            ;;
        --report-dir)
            ALLURE_REPORT_DIR="$2"
            shift 2
            ;;
        --force)
            FORCE=true
            shift
            ;;
        --sample-only)
            SAMPLE_ONLY=true
            shift
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Handle sample-only mode
if [ "$SAMPLE_ONLY" = true ]; then
    log_info "Creating sample results only..."
    create_sample_results
    exit 0
fi

# Handle force mode
if [ "$FORCE" = true ]; then
    log_info "Force mode enabled - will generate reports even without results"
    check_allure_results_exist() { return 0; }
    count_allure_results() { echo "0"; }
fi

# Execute main function
main "$@"