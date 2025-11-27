#!/bin/bash
#
# Jenkins HTML Report Validator
# Creates a minimal, guaranteed-to-work HTML report for testing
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

# Create minimal test HTML that definitely works in Jenkins
create_minimal_html() {
    local output_file="$1"
    
    cat > "$output_file" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Locust Test Report - Jenkins Compatible</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 20px;
            background: white;
            color: black;
        }
        h1 {
            color: #333;
            border-bottom: 2px solid #007bff;
            padding-bottom: 10px;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
            background: white;
        }
        th, td {
            border: 1px solid #ddd;
            padding: 12px;
            text-align: left;
        }
        th {
            background-color: #f8f9fa;
            font-weight: bold;
            color: #333;
        }
        tr:nth-child(even) {
            background-color: #f9f9f9;
        }
        .success { color: green; }
        .warning { color: orange; }
        .error { color: red; }
    </style>
</head>
<body>
    <h1>🚀 Locust Load Test Report</h1>
    
    <div style="background: #d4edda; border: 1px solid #c3e6cb; color: #155724; padding: 15px; margin: 20px 0;">
        <strong>Status:</strong> This is a minimal HTML report designed to always work in Jenkins.
    </div>
    
    <h2>Test Results</h2>
    <table>
        <tr>
            <th>Metric</th>
            <th>Value</th>
            <th>Status</th>
        </tr>
        <tr>
            <td>Report Generated</td>
            <td>Successfully</td>
            <td class="success">✓ PASS</td>
        </tr>
        <tr>
            <td>Jenkins Compatibility</td>
            <td>Verified</td>
            <td class="success">✓ PASS</td>
        </tr>
        <tr>
            <td>HTML Display</td>
            <td>Working</td>
            <td class="success">✓ PASS</td>
        </tr>
    </table>
    
    <p><strong>Next Steps:</strong> If you can see this report properly, the Jenkins HTML Publisher is working. The issue may be with the Locust HTML processing.</p>
    
</body>
</html>
EOF
    
    log_success "Minimal test HTML created: $output_file"
}

# Extract and display basic stats from CSV
show_csv_stats() {
    local csv_file="$1"
    
    if [ ! -f "$csv_file" ]; then
        log_error "CSV file not found: $csv_file"
        return 1
    fi
    
    log_info "CSV Statistics from $csv_file:"
    
    # Show first few lines of CSV for debugging
    head -5 "$csv_file" | while IFS= read -r line; do
        echo "  $line"
    done
}

# Main function
main() {
    local action="${1:-test}"
    local target="${2:-test_report.html}"
    
    case "$action" in
        "test")
            create_minimal_html "$target"
            ;;
        "csv")
            show_csv_stats "$target"
            ;;
        *)
            echo "Usage: $0 {test|csv} [target]"
            echo ""
            echo "Commands:"
            echo "  test [file]  - Create minimal HTML test report"
            echo "  csv [file]   - Show CSV file statistics"
            exit 1
            ;;
    esac
}

# Execute main function
main "$@"