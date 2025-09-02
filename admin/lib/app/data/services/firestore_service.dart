import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Access Firestore instance
  FirebaseFirestore get firestore => _firestore;
  
  // Get collection references
  CollectionReference get usersCollection => _firestore.collection('users');
  CollectionReference get loansCollection => _firestore.collection('loans');
  CollectionReference get adminActionsCollection => _firestore.collection('admin_actions');
  
  // Observable to track connection status
  final RxBool isConnected = true.obs;
  
  // Initialize service
  Future<FirestoreService> init() async {
    debugPrint('FirestoreService initialized');
    
    try {
      // Check if Firestore is accessible by fetching settings
      await _firestore.collection('_firestore_check_').get();
      debugPrint('Successfully connected to Firestore');
      isConnected.value = true;

      // Set up connection state listener
      _setupConnectionListener();
      
      return this;
    } catch (e) {
      debugPrint('Failed to initialize Firestore: $e');
      isConnected.value = false;
      // Return the service instance even if initialization failed
      // so the app can continue and retry later
      return this;
    }
  }
  
  // Setup listener for Firestore connection state
  void _setupConnectionListener() {
    // Listen to network status changes
    FirebaseFirestore.instance.disableNetwork().then((_) {
      // Re-enable network to test connection
      FirebaseFirestore.instance.enableNetwork().then((_) {
        isConnected.value = true;
        debugPrint('Firebase connection re-established');
      }).catchError((error) {
        isConnected.value = false;
        debugPrint('Firebase connection failed: $error');
      });
    });
  }
  
  // Create a document with auto-generated ID
  Future<DocumentReference?> createDocument(
    String collection, 
    Map<String, dynamic> data
  ) async {
    try {
      return await _firestore.collection(collection).add(data);
    } catch (e) {
      debugPrint('Error creating document in $collection: $e');
      return null;
    }
  }
  
  // Create or update a document with specific ID
  Future<bool> setDocument(
    String collection, 
    String docId, 
    Map<String, dynamic> data,
    {bool merge = true}
  ) async {
    try {
      await _firestore.collection(collection).doc(docId).set(data, SetOptions(merge: merge));
      return true;
    } catch (e) {
      debugPrint('Error setting document $docId in $collection: $e');
      return false;
    }
  }
  
  // Update a document
  Future<bool> updateDocument(
    String collection, 
    String docId, 
    Map<String, dynamic> data
  ) async {
    try {
      await _firestore.collection(collection).doc(docId).update(data);
      return true;
    } catch (e) {
      debugPrint('Error updating document $docId in $collection: $e');
      return false;
    }
  }
  
  // Delete a document
  Future<bool> deleteDocument(String collection, String docId) async {
    try {
      await _firestore.collection(collection).doc(docId).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting document $docId from $collection: $e');
      return false;
    }
  }
  
  // Get a document by ID
  Future<DocumentSnapshot?> getDocument(String collection, String docId) async {
    try {
      return await _firestore.collection(collection).doc(docId).get();
    } catch (e) {
      debugPrint('Error getting document $docId from $collection: $e');
      return null;
    }
  }
  
  // Query documents with conditions
  Future<QuerySnapshot?> queryDocuments(
    String collection, 
    List<QueryCondition> conditions
  ) async {
    try {
      Query query = _firestore.collection(collection);
      
      for (var condition in conditions) {
        query = query.where(
          condition.field, 
          isEqualTo: condition.isEqualTo,
          isGreaterThan: condition.isGreaterThan,
          isGreaterThanOrEqualTo: condition.isGreaterThanOrEqualTo,
          isLessThan: condition.isLessThan,
          isLessThanOrEqualTo: condition.isLessThanOrEqualTo,
          arrayContains: condition.arrayContains,
          arrayContainsAny: condition.arrayContainsAny,
          whereIn: condition.whereIn,
          whereNotIn: condition.whereNotIn,
          isNull: condition.isNull,
        );
      }
      
      return await query.get();
    } catch (e) {
      debugPrint('Error querying documents from $collection: $e');
      return null;
    }
  }
}

// Helper class for query conditions
class QueryCondition {
  final String field;
  final dynamic isEqualTo;
  final dynamic isGreaterThan;
  final dynamic isGreaterThanOrEqualTo;
  final dynamic isLessThan;
  final dynamic isLessThanOrEqualTo;
  final dynamic arrayContains;
  final List<dynamic>? arrayContainsAny;
  final List<dynamic>? whereIn;
  final List<dynamic>? whereNotIn;
  final bool? isNull;
  
  QueryCondition(
    this.field, {
    this.isEqualTo,
    this.isGreaterThan,
    this.isGreaterThanOrEqualTo,
    this.isLessThan,
    this.isLessThanOrEqualTo,
    this.arrayContains,
    this.arrayContainsAny,
    this.whereIn,
    this.whereNotIn,
    this.isNull,
  });
} 