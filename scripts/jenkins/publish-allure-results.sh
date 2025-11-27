#!/bin/bash

# ================================================================================
# Jenkins Post-Build Allure Results Publisher
# ================================================================================
# Description: Publishes Allure test results via Jenkins plugin in post-build phase
# Author: Jenkins Pipeline Automation
# Version: 1.0
# Usage: ./scripts/jenkins/publish-allure-results.sh [allure-path]
# ================================================================================

set -euo pipefail

# Color codes for enhanced logging
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly PURPLE='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_success() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_debug() { echo -e "${PURPLE}[DEBUG]${NC} $*"; }
log_allure() { echo -e "${CYAN}[ALLURE]${NC} $*"; }

# Function to show usage
show_usage() {
    echo "Usage: $0 [allure-path]"
    echo ""
    echo "Parameters:"
    echo "  allure-path    Optional path to Allure CLI binary (auto-detected if not provided)"
    echo ""
    echo "Environment Variables:"
    echo "  ALLURE_BIN     Path to Allure CLI binary"
    echo "  WORKSPACE      Jenkins workspace path"
    echo "  BUILD_NUMBER   Jenkins build number"
    echo ""
    echo "Examples:"
    echo "  $0                                           # Auto-detect Allure CLI"
    echo "  $0 /usr/local/bin/allure                    # Use specific Allure CLI"
    echo "  $0 \${WORKSPACE}/jenkins-tools/allure-2.24.0/bin/allure"
}

# Function to detect Allure CLI installation
detect_allure_cli() {
    local allure_path=""
    
    # Priority 1: Command line argument
    if [[ $# -gt 0 && -n "${1:-}" ]]; then
        allure_path="$1"
        log_debug "Using provided Allure path: $allure_path" >&2
    # Priority 2: Environment variable
    elif [[ -n "${ALLURE_BIN:-}" ]]; then
        allure_path="$ALLURE_BIN"
        log_debug "Using ALLURE_BIN environment variable: $allure_path" >&2
    # Priority 3: Jenkins tools directory (primary path)
    elif [[ -n "${WORKSPACE:-}" && -f "${WORKSPACE}/jenkins-tools/allure-2.24.0/bin/allure" ]]; then
        allure_path="${WORKSPACE}/jenkins-tools/allure-2.24.0/bin/allure"
        log_debug "Using Jenkins tools Allure: $allure_path" >&2
    # Priority 4: Jenkins tools directory (alternative path)
    elif [[ -n "${WORKSPACE:-}" && -f "${WORKSPACE}/tools/allure/allure-2.24.0/bin/allure" ]]; then
        allure_path="${WORKSPACE}/tools/allure/allure-2.24.0/bin/allure"
        log_debug "Using Jenkins tools Allure (alternative): $allure_path" >&2
    # Priority 5: System installation
    elif command -v allure >/dev/null 2>&1; then
        allure_path="allure"
        log_debug "Using system Allure installation" >&2
    else
        log_error "No Allure installation found" >&2
        log_debug "Checked locations:" >&2
        log_debug "  - Command line argument: ${1:-'not provided'}" >&2
        log_debug "  - ALLURE_BIN environment: ${ALLURE_BIN:-'not set'}" >&2
        log_debug "  - Jenkins tools: ${WORKSPACE:-'WORKSPACE not set'}/jenkins-tools/allure-2.24.0/bin/allure" >&2
        log_debug "  - System PATH: $(command -v allure 2>/dev/null || echo 'not found')" >&2
        return 1
    fi
    
    echo "$allure_path"
    return 0
}

# Function to verify Allure CLI
verify_allure_cli() {
    local allure_path="$1"
    
    log_debug "Verifying Allure CLI at: $allure_path"
    
    # Try to execute allure --version to verify it works
    if [[ "$allure_path" == "allure" ]]; then
        # System installation
        if command -v allure >/dev/null 2>&1; then
            log_success "System Allure installation verified"
            if allure --version >/dev/null 2>&1; then
                allure --version
                return 0
            else
                log_error "System Allure command fails to execute"
                return 1
            fi
        else
            log_error "System Allure command not found in PATH"
            return 1
        fi
    else
        # File-based installation
        log_debug "Checking if file exists and is executable: $allure_path"
        if [[ -f "$allure_path" ]]; then
            log_success "Allure binary found at: $allure_path"
            ls -la "$allure_path" || log_warn "Cannot list file details"
            
            # Check if executable
            if [[ -x "$allure_path" ]]; then
                log_debug "Binary is executable, testing version command..."
                if "$allure_path" --version >/dev/null 2>&1; then
                    "$allure_path" --version
                    return 0
                else
                    log_error "Allure binary exists but --version command fails"
                    return 1
                fi
            else
                log_error "Allure binary exists but is not executable"
                return 1
            fi
        else
            log_error "Allure binary file not found at: $allure_path"
            
            # Try to find what's at that location
            local dir_path
            dir_path=$(dirname "$allure_path")
            if [[ -d "$dir_path" ]]; then
                log_debug "Directory exists, listing contents:"
                ls -la "$dir_path" 2>/dev/null || log_debug "Cannot list directory contents"
            else
                log_debug "Directory does not exist: $dir_path"
            fi
            return 1
        fi
    fi
}

# Function to check and analyze allure-results
check_allure_results() {
    log_debug "Checking allure-results before HTML generation:"
    
    if [[ -d "allure-results" ]]; then
        log_info "allure-results directory contents:"
        ls -la allure-results/
        
        local file_count
        file_count=$(find allure-results -name '*.json' -o -name '*.xml' 2>/dev/null | wc -l)
        log_info "Number of result files: $file_count"
        
        if [[ -d allure-results ]]; then
            local dir_size
            dir_size=$(du -sh allure-results 2>/dev/null | cut -f1 || echo "unknown")
            log_info "Total size of results: $dir_size"
        fi
        
        # Check for specific file types
        local json_count xml_count props_count
        json_count=$(find allure-results -name '*.json' 2>/dev/null | wc -l || echo 0)
        xml_count=$(find allure-results -name '*.xml' 2>/dev/null | wc -l || echo 0)
        props_count=$(find allure-results -name '*.properties' 2>/dev/null | wc -l || echo 0)
        
        log_debug "JSON files: $json_count"
        log_debug "XML files: $xml_count"
        log_debug "Properties files: $props_count"
        
        return 0
    else
        log_error "allure-results directory not found!"
        return 1
    fi
}

# Function to generate Allure HTML report
generate_allure_report() {
    local allure_path="$1"
    
    log_allure "Generating HTML report using: $allure_path"
    
    # Clean previous reports
    rm -rf allure-report
    
    # Generate new report
    "$allure_path" generate allure-results --output allure-report --clean
    
    # Verify report generation
    if [[ -d "allure-report" && -f "allure-report/index.html" ]]; then
        log_success "Allure HTML report generated successfully"
        
        # Get report size
        if [[ -d "allure-report" ]]; then
            local report_size
            report_size=$(du -sh allure-report 2>/dev/null | cut -f1 || echo "unknown")
            log_info "Report size: $report_size"
        fi
        
        # Get index file size
        if [[ -f "allure-report/index.html" ]]; then
            local index_size
            if command -v stat >/dev/null 2>&1; then
                # Try Linux stat first, then macOS stat
                index_size=$(stat -c%s allure-report/index.html 2>/dev/null || stat -f%z allure-report/index.html 2>/dev/null || echo "unknown")
                log_info "Index file size: $index_size bytes"
            fi
        fi
        
        # Additional verification of HTML content
        log_debug "First 10 lines of index.html:"
        head -10 allure-report/index.html
        
        log_debug "HTML file contains:"
        local html_tags
        html_tags=$(grep -c "<" allure-report/index.html 2>/dev/null || echo 0)
        if [[ $html_tags -gt 0 ]]; then
            echo " HTML tags found ($html_tags)"
        else
            echo " No HTML tags found"
        fi
        
        # Check for critical Allure components
        if grep -q "allure" allure-report/index.html 2>/dev/null; then
            log_success "HTML contains Allure references"
        else
            log_warn "HTML may not contain proper Allure content"
        fi
        
        # List all generated files
        log_debug "Generated report structure:"
        ls -la allure-report/
        
        return 0
    else
        log_error "Allure HTML report generation failed"
        log_debug "Directory contents after generation attempt:"
        ls -la || true
        return 1
    fi
}

# Function to create Jenkins CSP-compliant wrapper
create_jenkins_wrapper() {
    log_info "Creating Jenkins CSP-compliant report wrapper..."
    
    cat > allure-report/jenkins-wrapper.html << 'EOF'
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
        .build-info {
            background: #f8f9fa;
            padding: 15px;
            border-radius: 5px;
            margin: 20px 0;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>📊 Allure Test Report</h1>
        <div class="description">
            This report contains comprehensive test results including API tests and load tests. 
            Click the link below to view the full interactive report.
        </div>
        <div class="build-info">
            <p><strong>Generated on:</strong> $(date '+%Y-%m-%d %H:%M:%S')</p>
            <p><strong>Build:</strong> ${BUILD_NUMBER:-'Unknown'}</p>
            <p><strong>Jenkins Job:</strong> ${JOB_NAME:-'Unknown'}</p>
        </div>
        <a href="index.html" class="report-link">🔍 View Full Allure Report</a>
        <div style="margin-top: 20px;">
            <p><small>Report generated by Jenkins Allure Publisher Script</small></p>
        </div>
    </div>
</body>
</html>
EOF
    
    log_success "Jenkins wrapper created at allure-report/jenkins-wrapper.html"
}

# Function to count and validate Allure results
count_allure_results() {
    if [[ -d "allure-results" ]]; then
        find allure-results -name '*.json' -o -name '*.xml' 2>/dev/null | wc -l | tr -d ' '
    else
        echo "0"
    fi
}

# Main execution function
main() {
    log_allure "Starting post-build Allure results publication..."
    
    # Handle help option
    if [[ "${1:-}" =~ ^(-h|--help)$ ]]; then
        show_usage
        exit 0
    fi
    
    # Check if allure-results directory exists
    if [[ ! -d "allure-results" ]]; then
        log_warn "allure-results directory not found"
        log_info "No Allure results to publish"
        exit 0
    fi
    
    # Count results
    local results_count
    results_count=$(count_allure_results)
    
    if [[ "$results_count" == "0" ]]; then
        log_warn "No Allure test results found for Jenkins plugin"
        log_info "allure-results directory exists but contains no .json or .xml files"
        exit 0
    fi
    
    log_allure "Publishing $results_count test results via Jenkins Allure plugin..."
    
    # Detect and verify Allure CLI
    local allure_path
    if ! allure_path=$(detect_allure_cli "${1:-}"); then
        log_error "Could not detect Allure CLI installation"
        exit 1
    fi
    
    log_debug "Using Allure path: $allure_path"
    log_debug "ALLURE_BIN environment variable: ${ALLURE_BIN:-'not set'}"
    
    # Verify Allure CLI
    if ! verify_allure_cli "$allure_path"; then
        log_error "Allure CLI verification failed for: $allure_path"
        
        # Try to find alternative installations
        log_debug "Searching for alternative allure installations..."
        local fallback_found=false
        
        if [[ -n "${WORKSPACE:-}" ]]; then
            log_debug "Searching workspace for allure binaries..."
            while IFS= read -r -d '' alternative_allure; do
                log_debug "Testing alternative: $alternative_allure"
                if verify_allure_cli "$alternative_allure"; then
                    log_info "Using alternative Allure installation: $alternative_allure"
                    allure_path="$alternative_allure"
                    fallback_found=true
                    break
                fi
            done < <(find "${WORKSPACE}" -name "allure" -type f -print0 2>/dev/null)
        fi
        
        # Try system installation as last resort
        if [[ "$fallback_found" == false ]] && command -v allure >/dev/null 2>&1; then
            log_debug "Trying system allure installation as fallback..."
            if verify_allure_cli "allure"; then
                log_info "Using system allure installation as fallback"
                allure_path="allure"
                fallback_found=true
            fi
        fi
        
        if [[ "$fallback_found" == false ]]; then
            log_error "No working Allure installation found"
            exit 1
        fi
    fi
    
    # Check and analyze allure-results
    if ! check_allure_results; then
        log_error "allure-results validation failed"
        exit 1
    fi
    
    # Generate Allure HTML report
    if ! generate_allure_report "$allure_path"; then
        log_error "Allure HTML report generation failed"
        exit 1
    fi
    
    # Create Jenkins wrapper
    create_jenkins_wrapper
    
    log_success "Allure post-build processing completed successfully"
    log_info "HTML report is ready for Jenkins plugin integration"
    log_info "Generated files:"
    log_info "  - allure-report/index.html (main report)"
    log_info "  - allure-report/jenkins-wrapper.html (CSP-compliant wrapper)"
    
    # Display access information
    echo ""
    log_allure "Report Access Information:"
    log_info "The Jenkins Allure plugin will now process these results"
    log_info "Generated HTML report can be accessed via Jenkins artifacts"
    log_info "CSP-compliant wrapper available for direct viewing in Jenkins"
}

# Script entry point
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi