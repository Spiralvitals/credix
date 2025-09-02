import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = Get.find<AuthService>();
  StreamSubscription<Position>? _positionStreamSubscription;
  Timer? _retryTimer;
  final int _maxRetries = 5;
  int _retryCount = 0;
  final RxBool isLocationEnabled = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Check if location updates were previously enabled
    _checkAndRestoreLocationUpdates();
  }

  Future<void> _checkAndRestoreLocationUpdates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wasEnabled = prefs.getBool('locationUpdatesEnabled') ?? false;
      
      if (wasEnabled && _authService.isLoggedIn.value == true) {
        print('Restoring location updates...');
        await startLocationUpdates();
      }
    } catch (e) {
      print('Error restoring location updates: $e');
    }
  }

  Future<bool> checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      // First check if location services are enabled
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled');
        isLocationEnabled.value = false;
        // Don't return false here, let the caller handle this
        return false;
      }

      permission = await Geolocator.checkPermission();
      print('Current location permission status: $permission');
      
      if (permission == LocationPermission.denied) {
        print('Location permission denied, requesting permission...');
        return false;
      }

      if (permission == LocationPermission.deniedForever) {
        print('Location permissions are permanently denied');
        isLocationEnabled.value = false;
        return false;
      }

      print('Location permission granted: $permission');
      isLocationEnabled.value = true;
      return true;
    } catch (e) {
      print('Error checking location permission: $e');
      isLocationEnabled.value = false;
      return false;
    }
  }

  Future<bool> requestLocationPermission() async {
    try {
      print('Requesting location permission...');
      final permission = await Geolocator.requestPermission();
      print('Location permission response: $permission');
      
      final isGranted = permission == LocationPermission.always || 
                       permission == LocationPermission.whileInUse;
      
      if (isGranted) {
        print('Location permission granted successfully');
        isLocationEnabled.value = true;
      } else {
        print('Location permission denied by user');
        isLocationEnabled.value = false;
      }
      
      return isGranted;
    } catch (e) {
      print('Error requesting location permission: $e');
      isLocationEnabled.value = false;
      return false;
    }
  }

  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (e) {
      print('Error opening location settings: $e');
      return false;
    }
  }

  Future<void> startLocationUpdates() async {
    print('Starting location updates...');
    
    try {
      // Check if location service is enabled first
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled, opening settings...');
        final opened = await openLocationSettings();
        if (!opened) {
          print('Failed to open location settings');
          return;
        }
        // Wait for user to enable location services
        await Future.delayed(Duration(seconds: 2));
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          print('Location services still disabled after settings');
          return;
        }
      }

      // Now check/request permission
      final hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        print('No location permission, requesting...');
        final permissionGranted = await requestLocationPermission();
        if (!permissionGranted) {
          print('Location permission denied by user');
          return;
        }
      }

      // Cancel any existing subscription
      await stopLocationUpdates();
      
      print('Getting initial position...');
      // First get current position to ensure everything is working
      final initialPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30)
      );
      
      print('Initial position obtained: ${initialPosition.latitude}, ${initialPosition.longitude}');
      
      // Update location immediately with initial position
      await updateUserLocation(initialPosition);
      
      final locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
        timeLimit: Duration(seconds: 30),
      );

      print('Starting position stream...');
      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) async {
          print('New location update received: ${position.latitude}, ${position.longitude}');
          _retryCount = 0;
          await updateUserLocation(position);
        },
        onError: (error) {
          print('Error in location stream: $error');
          _retryLocationUpdate();
        },
        cancelOnError: false,
      );

      // Save the state that location updates are enabled
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('locationUpdatesEnabled', true);
      isLocationEnabled.value = true;

      print('Location updates started successfully');
    } catch (e) {
      print('Error starting location updates: $e');
      isLocationEnabled.value = false;
      _retryLocationUpdate();
    }
  }

  void _retryLocationUpdate() {
    if (_retryCount < _maxRetries) {
      _retryCount++;
      _retryTimer?.cancel();
      _retryTimer = Timer(Duration(seconds: 10), () {
        print('Retrying location updates (attempt $_retryCount)');
        startLocationUpdates();
      });
    } else {
      print('Max retry attempts reached for location updates');
      _retryCount = 0;
      _retryTimer = Timer(Duration(minutes: 5), () {
        print('Attempting location updates after cooldown period');
        startLocationUpdates();
      });
    }
  }

  Future<void> stopLocationUpdates() async {
    _positionStreamSubscription?.cancel();
    _retryTimer?.cancel();
    
    // Update the saved state
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('locationUpdatesEnabled', false);
    isLocationEnabled.value = false;
    
    print('Location updates stopped');
  }

  Future<void> updateUserLocation([Position? position]) async {
    // Check if user is logged in
    if (_authService.isLoggedIn.value != true) {
      print('User not logged in, skipping location update');
      return;
    }

    final user = _authService.currentUser?.value;
    if (user == null || user.id.isEmpty) {
      print('No valid user ID found, skipping location update');
      return;
    }

    try {
      position ??= await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30)
      );

      final locationData = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'altitude': position.altitude,
        'speed': position.speed,
        'speedAccuracy': position.speedAccuracy,
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Update in user's location subcollection
      await _firestore.collection('users').doc(user.id)
          .collection('location')
          .doc('current')
          .set(locationData);

      // Update in main locations collection
      await _firestore.collection('locations')
          .doc(user.id)
          .set(locationData);

      // Update lastLocation in user document
      await _firestore.collection('users').doc(user.id).update({
        'lastLocation': {
          'latitude': position.latitude,
          'longitude': position.longitude,
        },
        'lastLocationUpdate': FieldValue.serverTimestamp(),
      });

      print('Location updated successfully for user ${user.id}');
    } catch (e) {
      print('Error updating location: $e');
      _retryLocationUpdate();
    }
  }

  @override
  void onClose() {
    _positionStreamSubscription?.cancel();
    _retryTimer?.cancel();
    super.onClose();
  }
} 