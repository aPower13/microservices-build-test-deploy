#!/usr/bin/env groovy

/**
 * Generates HTML landing page for Allure reports with CSP compliance
 * @param reportDir Directory containing the Allure report
 * @return Path to the generated landing page
 */
def call(String reportDir) {
    def templatePath = 'jenkins/templates/allure-landing.html'
    def landingPath = "${reportDir}/landing.html"
    
    echo "📄 Generating HTML landing page..."
    
    // Read the template
    def template = readFile templatePath
    
    // Replace placeholders with actual values
    def content = template
        .replace('BUILD_TIMESTAMP', new Date().format('yyyy-MM-dd HH:mm:ss'))
        .replace('BUILD_NUMBER', env.BUILD_NUMBER)
    
    // Write the landing page
    writeFile file: landingPath, text: content
    
    echo "✅ Landing page generated at: ${landingPath}"
    return landingPath
}