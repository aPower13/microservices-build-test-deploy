# Allure CLI Setup for Jenkins

## Overview
This setup provides multiple ways to handle Allure reporting in Jenkins:

1. **Automatic Allure CLI installation** (recommended)
2. **Jenkins Allure plugin** (if available)
3. **Graceful fallback** (if neither available)

## Current Implementation

### 1. Automatic CLI Installation
The Jenkinsfile now automatically downloads and installs Allure CLI 2.24.0 during the build process:

```bash
# Downloads from: https://github.com/allure-framework/allure2/releases/
# Installs to: ${WORKSPACE}/tools/allure/
# Adds to PATH: ${ALLURE_HOME}/bin
```

### 2. Test Script Integration
The `run_tests.sh` script has been updated to:
- Check for `ALLURE_HOME` environment variable
- Add Allure to PATH automatically
- Provide detailed error messages if Allure is not found
- Generate reports when available

### 3. Jenkins Pipeline Integration
The Jenkinsfile includes:
- Allure CLI installation in Environment Setup stage
- PATH configuration in API Tests stage
- Graceful error handling for Allure plugin

## Testing

### Local Testing
Run the Allure installation test:
```bash
./test-allure-installation.sh
```

### Jenkins Testing  
The pipeline will now:
1. Install Allure CLI automatically
2. Verify installation with version check
3. Use Allure for test reporting
4. Fall back gracefully if issues occur

## Troubleshooting

### "Allure CLI not found" Error
This should now be resolved by automatic installation.

### Network Issues
If Jenkins can't download Allure:
1. Check network connectivity to GitHub
2. Consider pre-installing Allure on Jenkins agents
3. Use Jenkins Allure plugin as alternative

### Plugin Alternative
If you prefer using Jenkins Allure plugin:
1. Install "Allure Jenkins Plugin" in Jenkins
2. The pipeline will automatically use it
3. Remove CLI installation section if not needed

## Files Modified

1. **Jenkinsfile**: Added Allure CLI installation and PATH management
2. **run_tests.sh**: Updated to use ALLURE_HOME environment variable  
3. **test-allure-installation.sh**: Test script to verify installation
4. **requirements.txt**: Already includes `allure-pytest` package

## Verification

After deployment, check Jenkins console for:
- ✅ Allure CLI installation success
- ✅ Version verification  
- ✅ Report generation
- ✅ Allure results publishing