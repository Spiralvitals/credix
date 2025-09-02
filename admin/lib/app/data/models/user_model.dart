import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String address;
  final String city;
  final String state;
  final String zipCode;
  final String country;
  final String kycStatus;
  final bool isAdmin;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String documentType;
  final String kycDocumentUrl;

  String get name => fullName;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phoneNumber = '',
    this.address = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.country = '',
    this.kycStatus = 'pending',
    this.isAdmin = false,
    required this.createdAt,
    required this.updatedAt,
    this.documentType = '',
    this.kycDocumentUrl = '',
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    try {
      // Handle different date formats from Firestore
      DateTime getDateTime(dynamic value) {
        if (value == null) {
          return DateTime.now();
        } else if (value is DateTime) {
          return value;
        } else if (value is Timestamp) {
          return value.toDate();
        } else if (value is int) {
          return DateTime.fromMillisecondsSinceEpoch(value);
        } else if (value is String) {
          return DateTime.parse(value);
        } else {
          debugPrint('Unhandled date type: ${value.runtimeType}');
          return DateTime.now();
        }
      }

      return UserModel(
        id: map['id'] ?? '',
        email: map['email'] ?? '',
        fullName: map['fullName'] ?? '',
        phoneNumber: map['phoneNumber'] ?? '',
        address: map['address'] ?? '',
        city: map['city'] ?? '',
        state: map['state'] ?? '',
        zipCode: map['zipCode'] ?? '',
        country: map['country'] ?? '',
        kycStatus: map['kycStatus'] ?? 'pending',
        isAdmin: map['isAdmin'] ?? false,
        createdAt: getDateTime(map['createdAt']),
        updatedAt: getDateTime(map['updatedAt']),
        documentType: map['documentType'] ?? '',
        kycDocumentUrl: map['kycDocumentUrl'] ?? '',
      );
    } catch (e) {
      debugPrint('Error parsing UserModel: $e');
      // Return a default user model if parsing fails
      return UserModel(
        id: map['id'] ?? '',
        email: map['email'] ?? '',
        fullName: map['fullName'] ?? '',
        isAdmin: map['isAdmin'] ?? false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'address': address,
      'city': city,
      'state': state,
      'zipCode': zipCode,
      'country': country,
      'kycStatus': kycStatus,
      'isAdmin': isAdmin,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'documentType': documentType,
      'kycDocumentUrl': kycDocumentUrl,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? address,
    String? city,
    String? state,
    String? zipCode,
    String? country,
    String? kycStatus,
    bool? isAdmin,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? documentType,
    String? kycDocumentUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      zipCode: zipCode ?? this.zipCode,
      country: country ?? this.country,
      kycStatus: kycStatus ?? this.kycStatus,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      documentType: documentType ?? this.documentType,
      kycDocumentUrl: kycDocumentUrl ?? this.kycDocumentUrl,
    );
  }
} 