# Loan App System

This repository contains two Flutter applications:
1. **Loan User App** (in `/loan` directory) - For users to apply for and manage their loans
2. **Loan Admin Dashboard** (in `/admin` directory) - For administrators to manage users, loans, and monitor the system

## ⚠️ IMPORTANT: Configuration Required

**This codebase has been sanitized for client delivery. All Firebase credentials, API keys, and sensitive information have been removed and replaced with placeholder values.**

**Before running the apps, you MUST configure your own Firebase projects and credentials. Please follow the setup guide below.**

## Project Structure

```
loan-app/
├── loan/              # User-facing loan application
│   ├── lib/           # App source code
│   ├── android/       # Android-specific files
│   ├── ios/           # iOS-specific files
│   ├── web/           # Web-specific files
│   └── ...
├── admin/             # Admin dashboard application
│   ├── lib/           # App source code 
│   ├── android/       # Android-specific files
│   ├── ios/           # iOS-specific files
│   ├── web/           # Web-specific files
│   └── ...
└── ...
```

## Firebase Configuration

This system uses two separate Firebase projects that need to be configured:

1. **User App Firebase Project** (TO BE CONFIGURED)
   - Stores user accounts, loan applications, etc.
   - All user data is stored here

2. **Admin App Firebase Project** (TO BE CONFIGURED)
   - Stores admin accounts and configuration
   - Has privileges to access and modify data in the user Firebase project

## 🚀 Quick Setup Guide

### Step 1: Read the Setup Guide
Please read the detailed setup guide: **[CLIENT_SETUP_GUIDE.md](CLIENT_SETUP_GUIDE.md)**

### Step 2: Configuration Template
All placeholder values are listed in: **[CONFIGURATION_TEMPLATE.md](CONFIGURATION_TEMPLATE.md)**

### Step 3: Essential Configuration Steps
1. Create two Firebase projects (user app and admin app)
2. Replace all placeholder values in the configuration files
3. Update package names and bundle IDs
4. Configure admin credentials
5. Deploy Firestore security rules
6. Create admin user accounts

## Running the Applications

### Prerequisites

- Flutter SDK installed (version 3.10.0 or higher recommended)
- Dart SDK installed
- Android Studio or Visual Studio Code with Flutter extensions
- A connected device or emulator

### Running Both Apps

We've provided a convenient script to run both applications simultaneously:

```batch
run_loan_app.bat
```

This will open two separate terminal windows running each application.

### Running Apps Individually

#### User App

```bash
cd loan
flutter pub get
flutter run
```

#### Admin App

```bash
cd admin
flutter pub get
flutter run
```

## Admin Authentication

The admin panel is configured to authenticate with both Firebase projects:

1. Signs in to the admin Firebase project using the admin credentials
2. Also authenticates with the user Firebase project to access user data

**Admin credentials need to be configured by the client. See the setup guide for details.**

## Troubleshooting

If you encounter issues:

1. **Configuration Issues**:
   - Ensure all placeholder values have been replaced with actual credentials
   - Verify Firebase projects are properly configured
   - Check that package names and bundle IDs are correct

2. **Clean and rebuild both projects**:
   ```bash
   cd loan
   flutter clean
   flutter pub get
   
   cd ../admin
   flutter clean
   flutter pub get
   ```

3. **Check Firebase connection**:
   - Ensure you have internet connectivity
   - Verify Firebase projects are properly configured
   - Check if Firebase credentials are valid
   - Ensure Firestore security rules are deployed

4. **Plugin Issues**:
   - If experiencing plugin registration errors, try:
   ```bash
   flutter pub cache repair
   flutter pub get
   ```

5. **Admin Authentication Issues**:
   - Verify admin user exists in both Firebase projects
   - Check that admin credentials are correctly configured
   - Ensure cross-app communication is properly set up

## License

This project is proprietary and confidential.
All rights reserved. 