# Loan App System - Client Setup Guide

This guide will help you configure the loan management system with your own Firebase projects and credentials.

## Prerequisites

- Flutter SDK (version 3.0.0 or higher)
- Firebase CLI installed
- Two Firebase projects (one for user app, one for admin app)
- Android Studio or VS Code with Flutter extensions

## Step 1: Create Firebase Projects

### 1.1 User App Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project named `your-loan-app` (or your preferred name)
3. Enable Authentication, Firestore Database, and Storage
4. Add Android app with package name: `com.yourcompany.loanapp`
5. Add iOS app with bundle ID: `com.yourcompany.loanapp`
6. Add Web app
7. Download the configuration files

### 1.2 Admin App Firebase Project
1. Create another Firebase project named `your-loan-admin` (or your preferred name)
2. Enable Authentication, Firestore Database, and Storage
3. Add Android app with package name: `com.yourcompany.loanadmin`
4. Add iOS app with bundle ID: `com.yourcompany.loanadmin`
5. Add Web app
6. Download the configuration files

## Step 2: Configure User App

### 2.1 Update Firebase Configuration
1. Replace the content in `loan/lib/firebase_options.dart` with your user app Firebase configuration
2. Replace the content in `loan/android/app/google-services.json` with your user app's google-services.json
3. For iOS, replace `loan/ios/Runner/GoogleService-Info.plist` with your user app's configuration

### 2.2 Update Package Names
1. In `loan/android/app/build.gradle`, update the `applicationId` to your package name
2. In `loan/ios/Runner.xcodeproj`, update the bundle identifier
3. Update any references to the old package name in the code

### 2.3 Configure Admin Credentials
1. In `loan/lib/app/data/services/auth_service.dart`, replace:
   - `YOUR_ADMIN_EMAIL` with your admin email
   - `YOUR_ADMIN_PASSWORD` with your admin password

## Step 3: Configure Admin App

### 3.1 Update Firebase Configuration
1. Replace the content in `admin/lib/firebase_options.dart` with your admin app Firebase configuration
2. Replace the content in `admin/android/app/google-services.json` with your admin app's google-services.json
3. For iOS, replace `admin/ios/Runner/GoogleService-Info.plist` with your admin app's configuration

### 3.2 Update Package Names
1. In `admin/android/app/build.gradle`, update the `applicationId` to your package name
2. In `admin/ios/Runner.xcodeproj`, update the bundle identifier

### 3.3 Configure Cross-App Communication
1. In `admin/lib/app/data/services/cross_app_service.dart`, replace:
   - `YOUR_USER_APP_API_KEY` with your user app's API key
   - `YOUR_USER_APP_APP_ID` with your user app's App ID
   - `YOUR_USER_APP_MESSAGING_SENDER_ID` with your user app's messaging sender ID
   - `YOUR_USER_APP_PROJECT_ID` with your user app's project ID

2. In `admin/lib/app/data/services/app_initializer.dart`, update the same values

### 3.4 Configure Admin Credentials
1. In `admin/lib/app/utils/admin_account_helper.dart`, replace:
   - `YOUR_ADMIN_EMAIL` with your admin email
   - `YOUR_ADMIN_PASSWORD` with your admin password

2. In `admin/lib/app/utils/user_firebase_helper.dart`, update the same credentials

3. In `admin/lib/app/data/services/auth_service.dart`, update the admin email check

## Step 4: Configure Firebase Security Rules

### 4.1 User App Firestore Rules
1. In `loan/firestore.rules`, replace `YOUR_ADMIN_EMAIL` with your admin email
2. Deploy the rules to your user app Firebase project:
   ```bash
   cd loan
   firebase deploy --only firestore:rules
   ```

### 4.2 Admin App Firestore Rules
1. In `admin/firestore.rules`, replace `YOUR_ADMIN_EMAIL` with your admin email
2. Deploy the rules to your admin app Firebase project:
   ```bash
   cd admin
   firebase deploy --only firestore:rules
   ```

## Step 5: Create Admin User

### 5.1 In User App Firebase Project
1. Go to Authentication > Users
2. Add a new user with your admin email and password
3. Go to Firestore Database
4. Create a document in the `users` collection with the admin's UID
5. Set the document fields:
   ```json
   {
     "email": "your-admin@email.com",
     "fullName": "Admin User",
     "isAdmin": true,
     "canAccessApp": true,
     "kycStatus": "verified"
   }
   ```

### 5.2 In Admin App Firebase Project
1. Go to Authentication > Users
2. Add the same admin user (same email and password)

## Step 6: Build and Test

### 6.1 Install Dependencies
```bash
# For user app
cd loan
flutter pub get

# For admin app
cd admin
flutter pub get
```

### 6.2 Build APKs
```bash
# For user app
cd loan
flutter build apk --release

# For admin app
cd admin
flutter build apk --release
```

**Note:** If the admin app release build fails due to network issues with downloading test dependencies, you can use the debug build:
```bash
cd admin
flutter build apk --debug
```

The debug APK will be located at `admin/build/app/outputs/flutter-apk/app-debug.apk`

### 6.3 Test the Apps
1. Install both APKs on test devices
2. Test user registration and login
3. Test admin login and functionality
4. Verify cross-app communication works

## Step 7: Production Deployment

### 7.1 Update App Icons and Branding
1. Replace app icons in `assets/images/` and `assets/icons/`
2. Update app names in `pubspec.yaml` files
3. Update app descriptions and metadata

### 7.2 Configure Production Firebase
1. Set up production Firebase projects
2. Configure production security rules
3. Set up monitoring and analytics
4. Configure backup and disaster recovery

### 7.3 Build Release APKs
```bash
# For user app
cd loan
flutter build apk --release --target-platform android-arm64

# For admin app
cd admin
flutter build apk --release --target-platform android-arm64
```

## Important Notes

1. **Security**: Never commit real credentials to version control
2. **Backup**: Always backup your Firebase data before making changes
3. **Testing**: Test thoroughly in development before deploying to production
4. **Monitoring**: Set up Firebase monitoring and alerts
5. **Updates**: Keep Firebase SDKs and Flutter dependencies updated

## Support

If you encounter any issues during setup, please refer to:
- [Firebase Documentation](https://firebase.google.com/docs)
- [Flutter Documentation](https://flutter.dev/docs)
- [Firebase Security Rules Guide](https://firebase.google.com/docs/firestore/security/get-started)

## Configuration Checklist

- [ ] User app Firebase project created and configured
- [ ] Admin app Firebase project created and configured
- [ ] Firebase configuration files updated in both apps
- [ ] Package names updated in both apps
- [ ] Admin credentials configured in both apps
- [ ] Cross-app communication configured
- [ ] Firestore security rules deployed
- [ ] Admin user created in both Firebase projects
- [ ] Apps built and tested successfully
- [ ] Production deployment completed

