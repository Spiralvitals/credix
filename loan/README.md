# Loan User App

**⚠️ IMPORTANT: This app has been sanitized for client delivery. All credentials and personal information have been removed.**

This is the user-facing loan application. For setup instructions, please refer to the main README.md file.

## Features

### User (Borrower) Features:
- Google Sign-In Authentication
- Profile Setup with contact details (phone, address)
- KYC Verification with document upload (Aadhar/PAN)
- Loan Dashboard:
  - View borrowed amounts
  - Check interest rates
  - Monitor EMI due dates
  - Make payments via UPI
- Apply for new loans with customizable amount and tenure

### Admin (Lender) Features:
- Admin Dashboard with overview of all loans
- User management and KYC approval
- Loan request approval/rejection system
- Configure loan terms (amount, interest, due dates)
- Mark payments as paid/unpaid

## Tech Stack

- **Flutter** for cross-platform mobile development
- **Firebase Authentication** for user authentication
- **Firebase Firestore** for database
- **Firebase Storage** for file storage
- **Cloudinary** for KYC document storage
- **GetX** for state management, routing, and dependency injection
- **UPI Intent** for payment integration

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

**For detailed setup instructions, please refer to:**
- `../CLIENT_SETUP_GUIDE.md` - Complete setup guide
- `../CONFIGURATION_TEMPLATE.md` - List of all configuration values needed

## Firebase Security Rules

### Firestore Rules
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // User profiles
    match /users/{userId} {
      allow read: if request.auth != null && (request.auth.uid == userId || get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true);
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Loans
    match /loans/{loanId} {
      allow read: if request.auth != null && (resource.data.userId == request.auth.uid || get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true);
      allow create: if request.auth != null;
      allow update, delete: if request.auth != null && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
      
      // Loan payments
      match /payments/{paymentId} {
        allow read: if request.auth != null && (get(/databases/$(database)/documents/loans/$(loanId)).data.userId == request.auth.uid || get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true);
        allow create: if request.auth != null;
        allow update, delete: if request.auth != null && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
      }
    }
  }
}
```

### Storage Rules
```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /kyc/{userId}/{filename} {
      allow read: if request.auth != null && (request.auth.uid == userId || get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true);
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## App Architecture

The project follows the GetX pattern with a clean architecture approach:

- **app/data/models**: Data models
- **app/data/services**: Services for API interaction
- **app/modules**: Feature modules with MVC pattern
- **app/routes**: App routing
- **app/utils**: Utility functions and helpers
- **app/widgets**: Reusable UI components

## License

This project is proprietary and confidential. All rights reserved.
