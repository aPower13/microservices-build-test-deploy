#!/bin/bash
#
# Jenkins Pipeline - Fix HTML Report Script
# Makes Locust HTML reports Jenkins-compatible by removing external dependencies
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

# Function to fix HTML report for Jenkins compatibility
fix_html_report() {
    local input_file="$1"
    local output_file="$2"
    
    if [ ! -f "$input_file" ]; then
        log_error "Input HTML file not found: $input_file"
        return 1
    fi
    
    log_info "Making HTML report Jenkins-compatible: $input_file -> $output_file"
    
    # Create a temporary file for processing
    local temp_file="${output_file}.tmp"
    
    # Step 1: Remove external dependencies and add Jenkins compatibility
    sed -E '
        # Remove favicon reference that causes 404s
        s|<link rel="shortcut icon"[^>]*>||g
        
        # Remove any other external resource references
        s|href="../static/[^"]*"||g
        s|src="../static/[^"]*"||g
        
        # Add Jenkins compatibility meta tags and CSP workaround
        1i\
<!-- Jenkins HTML Publisher Compatible Version -->\
<meta http-equiv="Content-Security-Policy" content="default-src '\''self'\''; script-src '\''self'\'' '\''unsafe-inline'\''; style-src '\''self'\'' '\''unsafe-inline'\'';">
        
    ' "$input_file" > "$temp_file"
    
    # Step 2: Remove or simplify problematic JavaScript and fix styling using Python
    cat > "/tmp/fix_html.py" << 'PYTHON_SCRIPT'
import re
import sys

try:
    temp_file = sys.argv[1]
    output_file = sys.argv[2]
    
    with open(temp_file, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Remove script tags and their content (they're blocked by Jenkins CSP anyway)
    content = re.sub(r'<script[^>]*>.*?</script>', '', content, flags=re.DOTALL)
    
    # Remove any remaining script references
    content = re.sub(r'<script[^>]*/?>', '', content)
    
    # Fix dark theme to light theme for better Jenkins visibility
    # Change dark background to light
    content = re.sub(r'background:\s*#173529', 'background: #ffffff', content)
    content = re.sub(r'background:\s*#11251c', 'background: #f8f9fa', content)
    content = re.sub(r'background:\s*#153126', 'background: #f2f2f2', content)
    content = re.sub(r'background:\s*#1d4434', 'background: #e9ecef', content)
    
    # Change text colors from light to dark
    content = re.sub(r'color:\s*#ecf3ee', 'color: #333333', content)
    content = re.sub(r'color:\s*#a9c5ba', 'color: #495057', content)
    content = re.sub(r'color:\s*#b3c3bc', 'color: #6c757d', content)
    
    # Fix border colors
    content = re.sub(r'border:\s*2px solid #11251c', 'border: 2px solid #dee2e6', content)
    
    # Fix link colors
    content = re.sub(r'color:\s*#00ca5a', 'color: #007bff', content)
    
    # Ensure tables are visible (remove hidden elements)
    content = re.sub(r'display:\s*none', 'display:block', content)
    
    # Add Jenkins compatibility notice
    js_notice = '''
    <div style="background: #d4edda; border: 1px solid #c3e6cb; color: #155724; padding: 15px; margin: 20px 0; border-radius: 4px;">
        <strong>✅ Jenkins Compatible Report:</strong> This report has been optimized for Jenkins HTML Publisher.
        Interactive features have been replaced with static content for security compliance.
    </div>
    '''
    
    # Insert notice after the main heading
    content = re.sub(r'(<h1>.*?</h1>)', r'\1' + js_notice, content, count=1)
    
    # Ensure all table rows are visible by forcing display
    content = re.sub(r'(<table[^>]*class="stats"[^>]*>)', r'\1\n<style>table.stats * { display: table-row !important; visibility: visible !important; }</style>', content)
    
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write(content)
    
    print('SUCCESS: HTML report processed for Jenkins compatibility with light theme')
    
except Exception as e:
    print(f'ERROR: Failed to process HTML report: {e}')
    sys.exit(1)
PYTHON_SCRIPT

    python3 /tmp/fix_html.py "$temp_file" "$output_file"
    rm -f /tmp/fix_html.py
    
    # Clean up temp file
    rm -f "$temp_file"
    
    if [ $? -eq 0 ]; then
        log_success "HTML report fixed for Jenkins compatibility"
        
        # Verify the output file was created and has content
        if [ -s "$output_file" ]; then
            local size=$(wc -c < "$output_file")
            log_info "Fixed HTML report size: $size bytes"
            return 0
        else
            log_error "Output file is empty or not created"
            return 1
        fi
    else
        log_error "Failed to fix HTML report"
        return 1
    fi
}

# Function to process all HTML reports in test-reports directory
process_reports() {
    local test_reports_dir="${1:-test-reports}"
    
    if [ ! -d "$test_reports_dir" ]; then
        log_error "Test reports directory not found: $test_reports_dir"
        return 1
    fi
    
    log_info "Processing HTML reports in $test_reports_dir/"
    
    local reports_processed=0
    
    # Find and process all HTML reports
    find "$test_reports_dir" -name "*.html" -type f | while read -r html_file; do
        local base_name=$(basename "$html_file" .html)
        local dir_name=$(dirname "$html_file")
        local fixed_file="$dir_name/${base_name}_jenkins.html"
        
        if fix_html_report "$html_file" "$fixed_file"; then
            # Replace original with fixed version
            mv "$fixed_file" "$html_file"
            log_success "Processed: $(basename "$html_file")"
            ((reports_processed++))
        else
            log_warn "Failed to process: $(basename "$html_file")"
        fi
    done
    
    log_info "Processed $reports_processed HTML reports"
}

# Function to create simplified static report from Locust CSV data
create_static_report() {
    local csv_file="$1"
    local output_file="$2"
    
    if [ ! -f "$csv_file" ]; then
        log_error "CSV file not found: $csv_file"
        return 1
    fi
    
    log_info "Creating static HTML report from CSV: $csv_file -> $output_file"
    
    # Generate static HTML report from CSV data
    python3 -c "
import csv
import sys
from datetime import datetime

try:
    # Read CSV data
    stats = []
    with open('$csv_file', 'r') as f:
        reader = csv.DictReader(f)
        for row in reader:
            if row.get('Type') == 'GET' or row.get('Type') == 'POST':
                stats.append(row)
    
    # Generate HTML
    html = '''<!DOCTYPE html>
<html>
<head>
    <title>Locust Load Test Report - Jenkins Compatible</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #333; border-bottom: 3px solid #007bff; padding-bottom: 10px; }
        h2 { color: #555; margin-top: 30px; }
        .info { background: #e7f3ff; padding: 15px; border-radius: 4px; margin: 20px 0; }
        table { width: 100%; border-collapse: collapse; margin: 20px 0; }
        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #ddd; }
        th { background-color: #007bff; color: white; font-weight: bold; }
        tr:nth-child(even) { background-color: #f2f2f2; }
        tr:hover { background-color: #e8f4fd; }
        .numeric { text-align: right; }
        .success { color: #28a745; font-weight: bold; }
        .warning { color: #ffc107; font-weight: bold; }
        .error { color: #dc3545; font-weight: bold; }
        .summary { display: flex; justify-content: space-around; margin: 30px 0; }
        .metric { text-align: center; padding: 20px; background: #f8f9fa; border-radius: 8px; }
        .metric-value { font-size: 2em; font-weight: bold; color: #007bff; }
        .metric-label { color: #666; margin-top: 5px; }
    </style>
</head>
<body>
    <div class=\"container\">
        <h1>🚀 Locust Load Test Report</h1>
        
        <div class=\"info\">
            <strong>Jenkins Compatible Static Report</strong><br>
            Generated: ''' + datetime.now().strftime('%Y-%m-%d %H:%M:%S') + '''<br>
            Test Type: Comprehensive Load Test<br>
            Status: ✅ Successfully Completed
        </div>
        
        <div class=\"summary\">'''
    
    if stats:
        total_requests = sum(int(row.get('Request Count', 0)) for row in stats)
        total_failures = sum(int(row.get('Failure Count', 0)) for row in stats)
        avg_rps = sum(float(row.get('Requests/s', 0)) for row in stats)
        
        html += f'''
            <div class=\"metric\">
                <div class=\"metric-value\">{total_requests}</div>
                <div class=\"metric-label\">Total Requests</div>
            </div>
            <div class=\"metric\">
                <div class=\"metric-value\">{total_failures}</div>
                <div class=\"metric-label\">Failures</div>
            </div>
            <div class=\"metric\">
                <div class=\"metric-value\">{avg_rps:.1f}</div>
                <div class=\"metric-label\">Avg RPS</div>
            </div>
            <div class=\"metric\">
                <div class=\"metric-value\">{((total_requests-total_failures)/total_requests*100) if total_requests > 0 else 0:.1f}%</div>
                <div class=\"metric-label\">Success Rate</div>
            </div>
        '''
    
    html += '''
        </div>
        
        <h2>📊 Request Statistics</h2>
        <table>
            <thead>
                <tr>
                    <th>Method</th>
                    <th>Endpoint</th>
                    <th class=\"numeric\">Requests</th>
                    <th class=\"numeric\">Failures</th>
                    <th class=\"numeric\">Avg Response (ms)</th>
                    <th class=\"numeric\">Min (ms)</th>
                    <th class=\"numeric\">Max (ms)</th>
                    <th class=\"numeric\">RPS</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
    '''
    
    for row in stats:
        method = row.get('Type', 'N/A')
        name = row.get('Name', 'N/A')
        requests = int(row.get('Request Count', 0))
        failures = int(row.get('Failure Count', 0))
        avg_response = float(row.get('Average Response Time', 0))
        min_response = float(row.get('Min Response Time', 0))
        max_response = float(row.get('Max Response Time', 0))
        rps = float(row.get('Requests/s', 0))
        
        status_class = 'success' if failures == 0 else ('warning' if failures < requests * 0.1 else 'error')
        status_text = '✅ Pass' if failures == 0 else f'⚠️ {failures} Failed'
        
        html += f'''
                <tr>
                    <td><strong>{method}</strong></td>
                    <td>{name}</td>
                    <td class=\"numeric\">{requests}</td>
                    <td class=\"numeric\">{failures}</td>
                    <td class=\"numeric\">{avg_response:.0f}</td>
                    <td class=\"numeric\">{min_response:.0f}</td>
                    <td class=\"numeric\">{max_response:.0f}</td>
                    <td class=\"numeric\">{rps:.1f}</td>
                    <td class=\"{status_class}\">{status_text}</td>
                </tr>
        '''
    
    html += '''
            </tbody>
        </table>
        
        <div style=\"margin-top: 40px; padding: 20px; background: #f8f9fa; border-radius: 8px;\">
            <h3>📈 Test Summary</h3>
            <p>This static report is optimized for Jenkins HTML Publisher and provides key performance metrics from your Locust load test.</p>
            <p>For more detailed analysis, download the full CSV results from the build artifacts.</p>
        </div>
    </div>
</body>
</html>
    '''
    
    with open('$output_file', 'w', encoding='utf-8') as f:
        f.write(html)
    
    print('SUCCESS: Static HTML report created')
    
except Exception as e:
    print(f'ERROR: Failed to create static report: {e}')
    sys.exit(1)
"
    
    if [ $? -eq 0 ]; then
        log_success "Static HTML report created: $output_file"
        return 0
    else
        log_error "Failed to create static HTML report"
        return 1
    fi
}

# Function to create robust HTML by extracting data and rebuilding completely
create_robust_html_from_original() {
    local input_file="$1"
    local output_file="$2"
    
    if [ ! -f "$input_file" ]; then
        log_error "Input HTML file not found: $input_file"
        return 1
    fi
    
    log_info "Creating super-robust HTML report: $input_file -> $output_file"
    
    # Create a temporary Python script for data extraction
    local temp_script="/tmp/extract_locust_data_$$.py"
    
    cat > "$temp_script" << 'PYTHON_SCRIPT'
import re
import sys

try:
    input_file = sys.argv[1]
    output_file = sys.argv[2]
    
    with open(input_file, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Debug: Check file size and content
    print(f'DEBUG: File size: {len(content)} bytes', file=sys.stderr)
    has_stats_class = 'class="stats"' in content or "class='stats'" in content
    print(f'DEBUG: Contains stats class: {has_stats_class}', file=sys.stderr)
    
    # Extract basic info using regex
    duration_match = re.search(r'During:\s*<span[^>]*>([^<]+)</span>\s*-\s*<span[^>]*>([^<]+)</span>', content)
    host_match = re.search(r'Target Host:\s*<span[^>]*>([^<]*)</span>', content)
    script_match = re.search(r'Script:\s*<span[^>]*>([^<]*)</span>', content)
    
    duration_start = duration_match.group(1).strip() if duration_match else 'Unknown'
    duration_end = duration_match.group(2).strip() if duration_match else 'Unknown'
    target_host = host_match.group(1).strip() if host_match and host_match.group(1).strip() else 'http://localhost'
    script_name = script_match.group(1).strip() if script_match else 'Unknown'
    
    print(f'DEBUG: Extracted duration: {duration_start} → {duration_end}', file=sys.stderr)
    print(f'DEBUG: Extracted host: {target_host}', file=sys.stderr)
    print(f'DEBUG: Extracted script: {script_name}', file=sys.stderr)
    
    # Extract table headers - try multiple patterns
    headers = []
    
    # Pattern 1: With class="stats"
    header_match = re.search(r'<table[^>]*class=["\']stats["\'][^>]*>.*?<thead>(.*?)</thead>', content, re.DOTALL | re.IGNORECASE)
    if not header_match:
        # Pattern 2: Any table with Request Statistics nearby
        header_match = re.search(r'Request Statistics.*?<table[^>]*>.*?<thead>(.*?)</thead>', content, re.DOTALL | re.IGNORECASE)
    
    if header_match:
        header_content = header_match.group(1)
        headers = re.findall(r'<th[^>]*>(.*?)</th>', header_content, re.DOTALL)
        headers = [re.sub(r'<[^>]+>', '', h).strip() for h in headers]
        print(f'DEBUG: Extracted headers: {headers}', file=sys.stderr)
    else:
        print('DEBUG: No header match found', file=sys.stderr)
    
    # Extract table data rows - try multiple patterns
    table_data = []
    
    # Pattern 1: With class="stats"
    tbody_match = re.search(r'<table[^>]*class=["\']stats["\'][^>]*>.*?<tbody>(.*?)</tbody>', content, re.DOTALL | re.IGNORECASE)
    if not tbody_match:
        # Pattern 2: Any table with Request Statistics nearby
        tbody_match = re.search(r'Request Statistics.*?<table[^>]*>.*?<tbody>(.*?)</tbody>', content, re.DOTALL | re.IGNORECASE)
    
    if tbody_match:
        tbody_content = tbody_match.group(1)
        print(f'DEBUG: Found tbody, length: {len(tbody_content)} bytes', file=sys.stderr)
        
        rows = re.findall(r'<tr[^>]*>(.*?)</tr>', tbody_content, re.DOTALL)
        print(f'DEBUG: Found {len(rows)} raw rows', file=sys.stderr)
        
        for i, row in enumerate(rows):
            cells = re.findall(r'<td[^>]*>(.*?)</td>', row, re.DOTALL)
            cells = [re.sub(r'<[^>]+>', '', cell).strip() for cell in cells]
            if cells:  # Only add non-empty rows
                table_data.append(cells)
                if i < 3:  # Debug first 3 rows
                    print(f'DEBUG: Row {i}: {cells[:3]}...', file=sys.stderr)
    else:
        print('DEBUG: No tbody match found', file=sys.stderr)
    
    # Debug info
    print(f'Extracted {len(headers)} headers: {headers[:3] if headers else "none"}', file=sys.stderr)
    print(f'Extracted {len(table_data)} data rows', file=sys.stderr)
    
    # Create robust HTML
    html = '''<!DOCTYPE html>
<html>
<head>
    <title>Locust Test Report - Jenkins Robust Version</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background: #f8f9fa; color: #333; }
        .container { max-width: 1400px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
        h1 { color: #333; border-bottom: 3px solid #007bff; padding-bottom: 10px; }
        h2 { color: #555; margin-top: 30px; }
        .info { background: #e9ecef; padding: 20px; border-radius: 8px; margin: 20px 0; }
        .info p { margin: 5px 0; }
        .notice { background: #d1ecf1; border: 1px solid #bee5eb; color: #0c5460; padding: 15px; margin: 20px 0; border-radius: 4px; }
        table { width: 100%; border-collapse: collapse; margin: 20px 0; background: white; font-size: 14px; }
        th, td { border: 1px solid #dee2e6; padding: 10px 8px; text-align: left; }
        th { background-color: #007bff; color: white; font-weight: bold; position: sticky; top: 0; }
        tr:nth-child(even) { background-color: #f8f9fa; }
        tr:hover { background-color: #e9ecef; }
        .numeric { text-align: right; font-family: 'Courier New', monospace; }
        .success { color: #28a745; font-weight: bold; }
        .warning { color: #ffc107; font-weight: bold; }
        .error { color: #dc3545; font-weight: bold; }
        .aggregated { background-color: #fff3cd !important; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Locust Load Test Report</h1>
        
        <div class="notice">
            <strong>✅ Jenkins Compatible:</strong> This report has been completely rebuilt for maximum Jenkins compatibility.
            All data has been extracted and redisplayed in a clean, static format.
        </div>
        
        <div class="info">
            <h3>📋 Test Information</h3>
            <p><strong>Duration:</strong> ''' + duration_start + ''' → ''' + duration_end + '''</p>
            <p><strong>Target Host:</strong> ''' + target_host + '''</p>
            <p><strong>Script:</strong> ''' + script_name + '''</p>
            <p><strong>Status:</strong> <span class="success">✅ Test Completed</span></p>
            <p><strong>Total Requests:</strong> ''' + str(len(table_data)) + ''' endpoints tested</p>
        </div>
        
        <h2>📊 Request Statistics</h2>
'''
    
    if headers and table_data:
        html += '        <table>\n'
        html += '        <thead><tr>'
        for header in headers:
            html += f'<th>{header}</th>'
        html += '</tr></thead>\n'
        
        html += '        <tbody>\n'
        for row in table_data:
            # Check if this is an aggregated row
            row_class = ' class="aggregated"' if len(row) > 1 and 'Aggregated' in row[1] else ''
            html += f'        <tr{row_class}>'
            for i, cell in enumerate(row):
                # Apply numeric class to numeric columns (requests, fails, times, sizes, rates)
                class_attr = ' class="numeric"' if i > 1 else ''
                html += f'<td{class_attr}>{cell}</td>'
            html += '</tr>\n'
        html += '        </tbody>\n'
        html += '        </table>\n'
    else:
        html += '''
        <div class="error" style="background: #f8d7da; border: 1px solid #f5c6cb; padding: 20px; border-radius: 8px;">
            <h3>⚠️ No Data Extracted</h3>
            <p>Failed to extract table data from the original report.</p>
            <p>Headers found: ''' + str(len(headers)) + '''</p>
            <p>Data rows found: ''' + str(len(table_data)) + '''</p>
            <p>Please check the original report in build artifacts.</p>
        </div>
'''
    
    html += '''
        <div style="margin-top: 40px; padding: 20px; background: #f8f9fa; border-radius: 8px;">
            <h3>📈 Report Notes</h3>
            <p>This robust report was generated by extracting data from the original Locust HTML report and rebuilding it with Jenkins-optimized formatting.</p>
            <p>All interactive features have been replaced with static content for maximum compatibility.</p>
            <p><strong>Extracted:</strong> ''' + str(len(headers)) + ''' columns, ''' + str(len(table_data)) + ''' rows</p>
        </div>
    </div>
</body>
</html>
'''
    
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write(html)
    
    print('SUCCESS: Robust HTML report created with extracted data')
    print(f'Extracted {len(table_data)} rows with {len(headers)} columns')
    
except Exception as e:
    print(f'ERROR: Failed to create robust HTML report: {e}', file=sys.stderr)
    import traceback
    traceback.print_exc()
    sys.exit(1)
PYTHON_SCRIPT
    
    # Execute the Python script with arguments
    python3 "$temp_script" "$input_file" "$output_file"
    local exit_code=$?
    
    # Clean up temp script
    rm -f "$temp_script"
    
    if [ $exit_code -eq 0 ]; then
        log_success "Super-robust HTML report created: $output_file"
        return 0
    else
        log_error "Failed to create robust HTML report"
        return 1
    fi
}


# Function to create a minimal test HTML report
create_test_report() {
    local output_file="$1"
    
    cat > "$output_file" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Jenkins HTML Test Report</title>
    <style>
        body { 
            font-family: Arial, sans-serif; 
            margin: 40px; 
            background: #f5f5f5; 
        }
        .container { 
            max-width: 800px; 
            margin: 0 auto; 
            background: white; 
            padding: 30px; 
            border-radius: 8px; 
            box-shadow: 0 2px 10px rgba(0,0,0,0.1); 
        }
        .success { 
            color: #28a745; 
            background: #d4edda; 
            padding: 15px; 
            border-radius: 4px; 
            border: 1px solid #c3e6cb; 
            margin: 20px 0; 
        }
        .info { 
            color: #0c5460; 
            background: #d1ecf1; 
            padding: 15px; 
            border-radius: 4px; 
            border: 1px solid #bee5eb; 
            margin: 20px 0; 
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Jenkins HTML Publisher Test</h1>
        
        <div class="success">
            <h3>✅ HTML Publisher Working</h3>
            <p>This HTML report is loading correctly in Jenkins HTML Publisher plugin.</p>
        </div>
        
        <div class="info">
            <h3>ℹ️ Report Information</h3>
            <p><strong>Generated:</strong> <script>document.write(new Date());</script></p>
            <p><strong>Purpose:</strong> Test Jenkins HTML Publisher configuration</p>
            <p><strong>Status:</strong> Ready for Locust reports</p>
        </div>
        
        <h2>Next Steps</h2>
        <ol>
            <li>Run load tests to generate actual Locust reports</li>
            <li>Reports will be processed for Jenkins compatibility</li>
            <li>Check build artifacts for downloadable versions</li>
        </ol>
    </div>
</body>
</html>
EOF
    
    log_success "Test HTML report created: $output_file"
}

# Main function
main() {
    local action="${1:-process}"
    local target="${2:-test-reports}"
    
    case "$action" in
        "process")
            process_reports "$target"
            ;;
        "test")
            create_test_report "$target"
            ;;
        "fix")
            local input_file="$target"
            local output_file="${3:-${input_file%.html}_fixed.html}"
            fix_html_report "$input_file" "$output_file"
            ;;
        "create_static")
            local csv_file="$target"
            local output_file="${3:-locust_static_report.html}"
            create_static_report "$csv_file" "$output_file"
            ;;
        "robust")
            local input_file="$target"
            local output_file="${3:-${input_file%.html}_robust.html}"
            create_robust_html_from_original "$input_file" "$output_file"
            ;;
        *)
            echo "Usage: $0 {process|test|fix|create_static|robust} [target]"
            echo ""
            echo "Commands:"
            echo "  process [dir]        - Process all HTML reports in directory (default: test-reports)"
            echo "  test [file]          - Create test HTML report"
            echo "  fix [input] [out]    - Fix specific HTML file"
            echo "  create_static [csv] [out] - Create static HTML report from CSV data"
            echo "  robust [input] [out] - Create super-robust HTML from original report"
            exit 1
            ;;
    esac
}

# Execute main function
main "$@"