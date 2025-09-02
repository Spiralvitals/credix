import 'package:get/get.dart';
import 'package:loan_app/app/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Firebase imports
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:loan_app/app/routes/app_pages.dart';

// Adding Timestamp alias for easier use (not used in mock version)
// typedef Timestamp = firestore.Timestamp;

class AuthService extends GetxService {
  // Admin credentials - TO BE CONFIGURED BY CLIENT
  static const String adminEmail = 'YOUR_ADMIN_EMAIL';
  static const String adminPassword = 'YOUR_ADMIN_PASSWORD';

  // Firebase instances
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Current user data
  final Rx<firebase_auth.User?> firebaseUser = Rx<firebase_auth.User?>(null);
  final Rx<UserModel?> _currentUser = Rx<UserModel?>(null);

  // User state getters
  final RxBool isLoggedIn = false.obs;
  bool get isProfileComplete =>
      _currentUser.value?.fullName.isNotEmpty == true &&
      _currentUser.value?.phoneNumber.isNotEmpty == true;
  bool get isKycVerified => _currentUser.value?.kycStatus == 'verified';
  bool get isAdmin => _currentUser.value?.isAdmin ?? false;
  Rx<UserModel?> get currentUser => _currentUser;

  String? get verificationId => _verificationId;
  String? _verificationId;

  // Development mode flag
  final bool _devMode = false;
  
  // Expose _devMode as a getter
  bool get isDevMode => _devMode;
  
  // Constructor that optionally accepts a useMockData parameter
  AuthService({bool useMockData = false}) {
    print('AuthService initialized with useMockData: $useMockData');
  }

  @override
  void onInit() {
    super.onInit();
    print('AuthService initialized');

    // Setup auth state changes listener
    _auth.authStateChanges().listen((firebase_auth.User? user) {
      firebaseUser.value = user;
      isLoggedIn.value = user != null;
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        _currentUser.value = null;
      }
    });
    
    // Check for saved preferences
    _checkSavedCredentials();
  }
  
  // Load user data from Firestore
  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        _currentUser.value = UserModel.fromMap({
          'id': uid,
          ...userData,
        });
        
        // Save to preferences for offline access
        final prefs = await SharedPreferences.getInstance();
        prefs.setBool('isLoggedIn', true);
        prefs.setString('userId', uid);
        prefs.setString('userEmail', userData['email'] ?? '');
        prefs.setString('userName', userData['fullName'] ?? 'User');
        prefs.setString('userPhone', userData['phoneNumber'] ?? '');
      }
    } catch (e) {
      print('Error loading user data: $e');
      
      // If permission error, fall back to local data if available
      if (e.toString().contains('permission-denied')) {
        print('Permission error, using local data if available');
        final prefs = await SharedPreferences.getInstance();
        final userName = prefs.getString('userName') ?? 'User';
        final userEmail = prefs.getString('userEmail') ?? '';
        
        // Create basic user with minimal information
        _currentUser.value = UserModel(
          id: uid,
          email: userEmail,
          fullName: userName,
          phoneNumber: prefs.getString('userPhone') ?? '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          kycStatus: 'pending', // Default to pending when working offline
        );
      }
    }
  }

  // Check for saved login credentials in SharedPreferences
  Future<void> _checkSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

      if (isLoggedIn && _auth.currentUser == null) {
        final userId = prefs.getString('userId');
        final userEmail = prefs.getString('userEmail');
        final userName = prefs.getString('userName');
        final userPhone = prefs.getString('userPhone');

        if (userId != null && userEmail != null && userName != null && userPhone != null) {
          // Create a user from saved credentials
          final savedUser = UserModel(
            id: userId,
            email: userEmail,
            fullName: userName,
            phoneNumber: userPhone,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          // Only set if current user is null
          if (_currentUser.value == null) {
            _currentUser.value = savedUser;
            print('User restored from preferences: $userId');
          }
        }
      }
    } catch (e) {
      print('Error checking saved credentials: $e');
    }
  }

  // Get current user
  Future<UserModel?> getCurrentUser() async {
    return _currentUser.value;
  }

  // Sign in with email and password
  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (userCredential.user != null) {
        final doc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
        
        if (doc.exists) {
          final userData = doc.data() as Map<String, dynamic>;
          final user = UserModel.fromMap({
            'id': userCredential.user!.uid,
            ...userData,
          });
          
          _currentUser.value = user;
          
          // Save to preferences
          final prefs = await SharedPreferences.getInstance();
          prefs.setBool('isLoggedIn', true);
          prefs.setString('userId', user.id);
          prefs.setString('userEmail', user.email);
          prefs.setString('userName', user.fullName);
          prefs.setString('userPhone', user.phoneNumber);
          
          // Navigate to home screen directly
          Get.offAllNamed(Routes.HOME);
          
          return user;
        } else {
          // Create a new user document if it doesn't exist
          final newUser = UserModel(
            id: userCredential.user!.uid,
            email: email,
            fullName: '',
            phoneNumber: '',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            kycStatus: 'pending',
          );
          
          await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
          _currentUser.value = newUser;
          
          // Navigate to home screen directly
          Get.offAllNamed(Routes.HOME);
          
          return newUser;
        }
      }
      
      return null;
    } catch (e) {
      print('Sign in error: $e');
      throw 'Authentication failed';
    }
  }

  // Sign in with Google
  Future<UserModel?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        return null;
      }
      
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      final userCredential = await _auth.signInWithCredential(credential);
      
      if (userCredential.user != null) {
        // Check if user exists in Firestore
        final doc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
        
        if (doc.exists) {
          // User exists, load their data
          final userData = doc.data() as Map<String, dynamic>;
          final user = UserModel.fromMap({
            'id': userCredential.user!.uid,
            ...userData,
          });
          
          _currentUser.value = user;
          return user;
        } else {
          // Create new user in Firestore
          final newUser = UserModel(
            id: userCredential.user!.uid,
            email: userCredential.user!.email ?? '',
            fullName: userCredential.user!.displayName ?? 'Google User',
            phoneNumber: '',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            kycStatus: 'pending',
          );
          
          await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
          
          _currentUser.value = newUser;
          return newUser;
        }
      }
      
      return null;
    } catch (e) {
      print('Google sign in error: $e');
      return null;
    }
  }

  // Sign up with email and password
  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (userCredential.user != null) {
        // Create user in Firestore
        final newUser = UserModel(
          id: userCredential.user!.uid,
          email: email,
          fullName: fullName,
          phoneNumber: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          kycStatus: 'pending',
        );
        
        await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
        
        _currentUser.value = newUser;
        
        // Save to preferences
        final prefs = await SharedPreferences.getInstance();
        prefs.setBool('isLoggedIn', true);
        prefs.setString('userId', newUser.id);
        prefs.setString('userEmail', newUser.email);
        prefs.setString('userName', newUser.fullName);
        prefs.setString('userPhone', newUser.phoneNumber);
        
        return newUser;
      }
      
      return null;
    } catch (e) {
      print('Sign up error: $e');
      throw 'Registration failed';
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      // Try to sign out of Google as well, if signed in
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        // Ignore any errors here
      }
      
      // Clear user data
      _currentUser.value = null;
      
      // Clear preferences
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('isLoggedIn', false);
      prefs.remove('userId');
      prefs.remove('userEmail');
      prefs.remove('userName');
      prefs.remove('userPhone');
    } catch (e) {
      print('Sign out error: $e');
      throw 'Sign out failed';
    }
  }

  // Update user profile (mock implementation)
  Future<void> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? address,
    String? city,
    String? state,
    String? zipCode,
    String? country,
  }) async {
    try {
      if (_currentUser.value != null) {
        // Update the current user with new values
        final updatedUser = UserModel(
          id: _currentUser.value!.id,
          email: _currentUser.value!.email,
          fullName: fullName,
          phoneNumber: phoneNumber,
          address: address ?? _currentUser.value!.address,
          city: city ?? _currentUser.value!.city,
          state: state ?? _currentUser.value!.state,
          zipCode: zipCode ?? _currentUser.value!.zipCode,
          country: country ?? _currentUser.value!.country,
          createdAt: _currentUser.value!.createdAt,
          updatedAt: DateTime.now(),
        );
        
        _currentUser.value = updatedUser;
      }
    } catch (e) {
      print('Update profile error: $e');
      throw 'Profile update failed';
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('Password reset email sent to: $email');
    } catch (e) {
      print('Reset password error: $e');
      throw 'Password reset failed';
    }
  }
  
  // Get all users (for admin)
  Future<List<UserModel>> getAllUsers() async {
    if (!isAdmin) {
      return [];
    }
    
    try {
      final snapshot = await _firestore.collection('users').get();
      
      final List<UserModel> usersList = [];
      
      for (var doc in snapshot.docs) {
        usersList.add(UserModel.fromMap({
          'id': doc.id,
          ...doc.data(),
        }));
      }
      
      return usersList;
    } catch (e) {
      print('Error fetching users: $e');
      return [];
    }
  }
  
  // Upload KYC document
  Future<bool> uploadKycDocument({
    required String documentType,
    required String documentFile,
    required String selfieFile,
  }) async {
    try {
      if (_currentUser.value == null || firebaseUser.value == null) {
        return false;
      }
      
      // Create update data
      final updateData = {
        'documentType': documentType,
        'kycDocumentUrl': documentFile, // In a real app, this would be a URL after upload
        'selfieUrl': selfieFile, // In a real app, this would be a URL after upload
        'kycStatus': 'pending', // Set to pending for admin review
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
      
      // Update Firestore
      await _firestore.collection('users').doc(firebaseUser.value!.uid).update(updateData);
      
      // Update local user model
      _currentUser.value = _currentUser.value!.copyWith(
        documentType: documentType,
        kycDocumentUrl: documentFile,
        kycStatus: 'pending',
        updatedAt: DateTime.now(),
      );
      
      return true;
    } catch (e) {
      print('KYC upload error: $e');
      return false;
    }
  }
  
  // Send OTP to phone number
  Future<bool> sendOtp(String phoneNumber) async {
    try {
      // In a production app, you would use Firebase Phone Authentication
      // This is a simplified version
      Completer<bool> completer = Completer<bool>();
      
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) {
          // Auto-verification completed (Android only)
          completer.complete(true);
        },
        verificationFailed: (e) {
          print('Phone verification failed: $e');
          completer.complete(false);
        },
        codeSent: (verificationId, resendToken) {
          _verificationId = verificationId;
          completer.complete(true);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
      
      return await completer.future;
    } catch (e) {
      print('Send OTP error: $e');
      return false;
    }
  }
  
  // Verify OTP
  Future<bool> verifyOtp(String otp) async {
    try {
      if (_verificationId == null) {
        return false;
      }
      
      // Create the credential
      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      
      // Sign in or link with credential
      if (firebaseUser.value != null) {
        // Link with existing account
        await firebaseUser.value!.linkWithCredential(credential);
      } else {
        // Sign in with phone number
        await _auth.signInWithCredential(credential);
      }
      
      return true;
    } catch (e) {
      print('Verify OTP error: $e');
      return false;
    }
  }
  
  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('Password reset email sent to: $email');
    } catch (e) {
      print('Password reset error: $e');
      throw 'Failed to send password reset email';
    }
  }

  // Method to manually set the current user (used for bypassing auth issues)
  void setCurrentUserDirectly({
    required String userId,
    required String email,
    required String fullName,
    required String phoneNumber,
  }) {
    try {
      final user = UserModel(
        id: userId,
        email: email,
        fullName: fullName,
        phoneNumber: phoneNumber,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        kycStatus: 'pending',
      );
      
      _currentUser.value = user;
      print('Current user set directly: $userId ($fullName)');
    } catch (e) {
      print('Error in setCurrentUserDirectly: $e');
    }
  }

  // Admin login method
  Future<UserModel?> adminLogin(String email, String password) async {
    try {
      // Check if email and password match admin credentials
      if (email.toLowerCase() == adminEmail.toLowerCase() && password == adminPassword) {
        // Create admin user
        final adminUser = UserModel(
          id: 'admin-${DateTime.now().millisecondsSinceEpoch}',
          email: adminEmail,
          fullName: 'Administrator',
          phoneNumber: '',
          isAdmin: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        _currentUser.value = adminUser;
        
        // Save to preferences
        final prefs = await SharedPreferences.getInstance();
        prefs.setBool('isLoggedIn', true);
        prefs.setString('userId', adminUser.id);
        prefs.setString('userEmail', adminUser.email);
        prefs.setString('userName', adminUser.fullName);
        prefs.setString('userPhone', adminUser.phoneNumber);
        prefs.setBool('isAdmin', true);
        
        return adminUser;
      }
      
      return null;
    } catch (e) {
      print('Admin login error: $e');
      return null;
    }
  }

  // Clear all user data (local only)
  Future<bool> clearAllUserData() async {
    try {
      // Sign out current user
      await signOut();
      
      // Clear all shared preferences 
      final prefs = await SharedPreferences.getInstance();
      
      // Clear all data
      await prefs.clear();
      
      // For extra safety, explicitly remove all known keys
      await prefs.remove('isLoggedIn');
      await prefs.remove('userId');
      await prefs.remove('userEmail');
      await prefs.remove('userName');
      await prefs.remove('userPhone');
      await prefs.remove('isAdmin');
      await prefs.remove('kycVerified');
      await prefs.remove('onboardingComplete');
      await prefs.remove('isFirstRun');
      await prefs.remove('loan_status_map');
      await prefs.remove('notifications');
      await prefs.remove('user_kyc_status');
      await prefs.remove('selectedLanguage');
            
      print('All local user data cleared successfully');
      return true;
    } catch (e) {
      print('Error clearing user data: $e');
      return false;
    }
  }
}
