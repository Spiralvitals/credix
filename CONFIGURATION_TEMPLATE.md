# Configuration Template

This file contains all the placeholder values that need to be replaced with your actual configuration.

## Firebase Configuration Placeholders

### User App Firebase
- `YOUR_PROJECT_ID` - Your user app Firebase project ID
- `YOUR_WEB_API_KEY` - Your user app web API key
- `YOUR_ANDROID_API_KEY` - Your user app Android API key
- `YOUR_IOS_API_KEY` - Your user app iOS API key
- `YOUR_MACOS_API_KEY` - Your user app macOS API key
- `YOUR_WINDOWS_API_KEY` - Your user app Windows API key
- `YOUR_WEB_APP_ID` - Your user app web App ID
- `YOUR_ANDROID_APP_ID` - Your user app Android App ID
- `YOUR_IOS_APP_ID` - Your user app iOS App ID
- `YOUR_MACOS_APP_ID` - Your user app macOS App ID
- `YOUR_WINDOWS_APP_ID` - Your user app Windows App ID
- `YOUR_MESSAGING_SENDER_ID` - Your user app messaging sender ID
- `YOUR_MEASUREMENT_ID` - Your user app measurement ID
- `YOUR_ANDROID_CLIENT_ID` - Your user app Android client ID
- `YOUR_IOS_CLIENT_ID` - Your user app iOS client ID

### Admin App Firebase
- `YOUR_ADMIN_PROJECT_ID` - Your admin app Firebase project ID
- `YOUR_ADMIN_WEB_API_KEY` - Your admin app web API key
- `YOUR_ADMIN_ANDROID_API_KEY` - Your admin app Android API key
- `YOUR_ADMIN_IOS_API_KEY` - Your admin app iOS API key
- `YOUR_ADMIN_MACOS_API_KEY` - Your admin app macOS API key
- `YOUR_ADMIN_WINDOWS_API_KEY` - Your admin app Windows API key
- `YOUR_ADMIN_WEB_APP_ID` - Your admin app web App ID
- `YOUR_ADMIN_ANDROID_APP_ID` - Your admin app Android App ID
- `YOUR_ADMIN_IOS_APP_ID` - Your admin app iOS App ID
- `YOUR_ADMIN_MACOS_APP_ID` - Your admin app macOS App ID
- `YOUR_ADMIN_WINDOWS_APP_ID` - Your admin app Windows App ID
- `YOUR_ADMIN_MESSAGING_SENDER_ID` - Your admin app messaging sender ID

### Cross-App Communication
- `YOUR_USER_APP_API_KEY` - User app API key for cross-app communication
- `YOUR_USER_APP_APP_ID` - User app App ID for cross-app communication
- `YOUR_USER_APP_MESSAGING_SENDER_ID` - User app messaging sender ID for cross-app communication
- `YOUR_USER_APP_PROJECT_ID` - User app project ID for cross-app communication

## Admin Credentials
- `YOUR_ADMIN_EMAIL` - Your admin email address
- `YOUR_ADMIN_PASSWORD` - Your admin password

## Package Names
- `com.yourcompany.loanapp` - User app package name
- `com.yourcompany.loanadmin` - Admin app package name

## Google Services Configuration
- `YOUR_PROJECT_NUMBER` - Your Firebase project number
- `YOUR_MOBILE_SDK_APP_ID` - Your mobile SDK App ID
- `YOUR_CERTIFICATE_HASH` - Your Android certificate hash
- `YOUR_WEB_CLIENT_ID` - Your web client ID

## Files to Update

### User App Files
1. `loan/lib/firebase_options.dart`
2. `loan/android/app/google-services.json`
3. `loan/lib/app/data/services/auth_service.dart`
4. `loan/firestore.rules`
5. `loan/android/app/build.gradle` (package name)
6. `loan/ios/Runner.xcodeproj` (bundle ID)

### Admin App Files
1. `admin/lib/firebase_options.dart`
2. `admin/android/app/google-services.json`
3. `admin/lib/app/data/services/cross_app_service.dart`
4. `admin/lib/app/data/services/app_initializer.dart`
5. `admin/lib/app/utils/admin_account_helper.dart`
6. `admin/lib/app/utils/user_firebase_helper.dart`
7. `admin/lib/app/data/services/auth_service.dart`
8. `admin/firestore.rules`
9. `admin/android/app/build.gradle` (package name)
10. `admin/ios/Runner.xcodeproj` (bundle ID)

## Quick Setup Commands

After updating all configuration files:

```bash
# Install dependencies
cd loan && flutter pub get
cd ../admin && flutter pub get

# Build APKs
cd ../loan && flutter build apk --release
cd ../admin && flutter build apk --release
```



