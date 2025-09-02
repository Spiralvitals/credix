class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String address;
  final String city;
  final String state;
  final String country;
  final String zipCode;
  final String documentType;
  final String kycDocumentUrl;
  final String kycStatus;
  final DateTime? kycSubmittedAt;
  final bool canAccessApp;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isAdmin;

  static const String defaultValue = '';

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phoneNumber,
    this.address = defaultValue,
    this.city = defaultValue,
    this.state = defaultValue,
    this.country = defaultValue,
    this.zipCode = defaultValue,
    this.documentType = defaultValue,
    this.kycDocumentUrl = defaultValue,
    this.kycStatus = 'pending',
    this.kycSubmittedAt,
    this.canAccessApp = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isAdmin = false,
  }) : this.createdAt = createdAt ?? DateTime.now(),
       this.updatedAt = updatedAt ?? DateTime.now();

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      country: json['country'] ?? '',
      zipCode: json['zipCode'] ?? '',
      documentType: json['documentType'] ?? '',
      kycDocumentUrl: json['kycDocumentUrl'] ?? '',
      kycStatus: json['kycStatus'] ?? 'pending',
      kycSubmittedAt: json['kycSubmittedAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['kycSubmittedAt'])
          : null,
      canAccessApp: json['canAccessApp'] ?? false,
      createdAt: json['createdAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'])
          : DateTime.now(),
      isAdmin: json['isAdmin'] ?? false,
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel.fromJson(map);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'zipCode': zipCode,
      'documentType': documentType,
      'kycDocumentUrl': kycDocumentUrl,
      'kycStatus': kycStatus,
      'kycSubmittedAt': kycSubmittedAt?.millisecondsSinceEpoch,
      'canAccessApp': canAccessApp,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'isAdmin': isAdmin,
    };
  }

  Map<String, dynamic> toMap() {
    return toJson();
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? address,
    String? city,
    String? state,
    String? country,
    String? zipCode,
    String? documentType,
    String? kycDocumentUrl,
    String? kycStatus,
    DateTime? kycSubmittedAt,
    bool? canAccessApp,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isAdmin,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      zipCode: zipCode ?? this.zipCode,
      documentType: documentType ?? this.documentType,
      kycDocumentUrl: kycDocumentUrl ?? this.kycDocumentUrl,
      kycStatus: kycStatus ?? this.kycStatus,
      kycSubmittedAt: kycSubmittedAt ?? this.kycSubmittedAt,
      canAccessApp: canAccessApp ?? this.canAccessApp,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }

  // Factory method for creating a basic user model
  factory UserModel.basic({
    required String id,
    required String email,
    required String fullName,
    required String phoneNumber,
    String? kycStatus,
  }) {
    return UserModel(
      id: id,
      email: email,
      fullName: fullName,
      phoneNumber: phoneNumber,
      address: defaultValue,
      city: defaultValue,
      state: defaultValue,
      country: defaultValue,
      zipCode: defaultValue,
      documentType: defaultValue,
      kycDocumentUrl: defaultValue,
      kycStatus: kycStatus ?? 'pending',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
