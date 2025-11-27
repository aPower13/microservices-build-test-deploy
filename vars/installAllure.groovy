#!/usr/bin/env groovy

/**
 * Installs Allure CLI tool in Jenkins workspace
 * @param version Allure version to install (default: from config)
 * @param installDir Directory to install Allure (default: from config)
 * @return Path to Allure executable
 */
def call(String version = null, String installDir = null) {
    // Load configuration
    def config = readYaml file: 'jenkins/pipeline-config.yaml'
    
    version = version ?: config.allure.version
    installDir = installDir ?: config.allure.install_directory
    
    def allureDir = "${env.WORKSPACE}/${installDir}/allure-${version}"
    def allureBin = "${allureDir}/bin/allure"
    
    // Check if already installed
    if (fileExists(allureBin)) {
        echo "✅ Allure ${version} already installed at ${allureDir}"
        return allureBin
    }
    
    echo "📦 Installing Allure CLI ${version}..."
    
    dir(installDir) {
        // Download and extract Allure
        sh """
            curl -L https://github.com/allure-framework/allure2/releases/download/${version}/allure-${version}.tgz -o allure.tgz
            tar -xzf allure.tgz
            rm allure.tgz
            chmod +x allure-${version}/bin/allure
        """
    }
    
    // Verify installation
    sh "${allureBin} --version"
    echo "✅ Allure CLI installed successfully"
    
    return allureBin
}