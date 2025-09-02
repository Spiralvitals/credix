# Loan Admin Dashboard

**⚠️ IMPORTANT: This app has been sanitized for client delivery. All credentials and personal information have been removed.**

Admin portal for the loan service application. This app is designed to be a separate APK from the user-facing app, with admin-only functionality.

## Features

- Admin-only login with secure authentication
- Dashboard with loan statistics and key metrics
- User management and KYC verification
- Loan approval and rejection
- View and manage all loans in the system
- Administrator settings

## Setup Instructions

**This app requires configuration before it can be used. Please follow the setup guide in the main project directory.**

### Prerequisites

- Flutter SDK (version 3.0.0 or higher)
- Firebase account
- Android Studio or VS Code

### Configuration Required

- Firebase project setup
- Google Services configuration
- Admin credentials configuration
- Package name updates
- Cross-app communication setup

**For detailed setup instructions, please refer to:**
- `../CLIENT_SETUP_GUIDE.md` - Complete setup guide
- `../CONFIGURATION_TEMPLATE.md` - List of all configuration values needed

### Building the App

#### Android

```bash
flutter build apk --release
```

The APK will be located at `build/app/outputs/flutter-apk/app-release.apk`

#### iOS

```bash
flutter build ios --release
```

Then use Xcode to archive and distribute the app.

## Architecture

The app follows the GetX pattern with:
- Models: Data models representing application entities
- Services: Business logic and Firebase communication
- Controllers: State management for UI
- Views: UI components

## Separate from User App

This admin app is designed to be completely separate from the user-facing app, with:
- Different package name/bundle ID
- Different app icon and branding
- Admin-only authentication
- Specialized admin features and UI

## Security

- Admin users are verified through Firebase authentication
- Only users with the `isAdmin` flag set to true can access this app
- All admin actions are logged for audit purposes
