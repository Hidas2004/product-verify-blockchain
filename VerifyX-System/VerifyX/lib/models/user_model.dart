class UserModel {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoURL;
  final String? phoneNumber;
  final DateTime createdAt;
  final DateTime lastLogin;
  final String userType; // 'consumer', 'brand', or 'admin'
  
  // Brand-specific fields
  final String? brandName;
  final String? brandAddress;
  final String? brandWebsite;
  final String? brandDescription;
  
  // Brand verification fields
  final String? accountStatus; // 'pending', 'approved', 'rejected', 'suspended'
  final String? businessLicense; // URL to business license image
  final String? taxCode; // Mã số thuế
  final String? rejectionReason; // Lý do từ chối
  final DateTime? verifiedAt; // Thời gian được phê duyệt
  final String? verifiedBy; // Admin ID đã phê duyệt

  UserModel({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoURL,
    this.phoneNumber,
    required this.createdAt,
    required this.lastLogin,
    this.userType = 'consumer',
    this.brandName,
    this.brandAddress,
    this.brandWebsite,
    this.brandDescription,
    this.accountStatus,
    this.businessLicense,
    this.taxCode,
    this.rejectionReason,
    this.verifiedAt,
    this.verifiedBy,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoURL': photoURL,
      'phoneNumber': phoneNumber,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin.toIso8601String(),
      'userType': userType,
      'brandName': brandName,
      'brandAddress': brandAddress,
      'brandWebsite': brandWebsite,
      'brandDescription': brandDescription,
      'accountStatus': accountStatus,
      'businessLicense': businessLicense,
      'taxCode': taxCode,
      'rejectionReason': rejectionReason,
      'verifiedAt': verifiedAt?.toIso8601String(),
      'verifiedBy': verifiedBy,
    };
  }

  // Create from Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'],
      photoURL: map['photoURL'],
      phoneNumber: map['phoneNumber'],
      createdAt: DateTime.parse(map['createdAt']),
      lastLogin: DateTime.parse(map['lastLogin']),
      userType: map['userType'] ?? 'consumer',
      brandName: map['brandName'],
      brandAddress: map['brandAddress'],
      brandWebsite: map['brandWebsite'],
      brandDescription: map['brandDescription'],
      accountStatus: map['accountStatus'],
      businessLicense: map['businessLicense'],
      taxCode: map['taxCode'],
      rejectionReason: map['rejectionReason'],
      verifiedAt: map['verifiedAt'] != null ? DateTime.parse(map['verifiedAt']) : null,
      verifiedBy: map['verifiedBy'],
    );
  }

  // Copy with method for updating
  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoURL,
    String? phoneNumber,
    DateTime? createdAt,
    DateTime? lastLogin,
    String? userType,
    String? brandName,
    String? brandAddress,
    String? brandWebsite,
    String? brandDescription,
    String? accountStatus,
    String? businessLicense,
    String? taxCode,
    String? rejectionReason,
    DateTime? verifiedAt,
    String? verifiedBy,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoURL: photoURL ?? this.photoURL,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      userType: userType ?? this.userType,
      brandName: brandName ?? this.brandName,
      brandAddress: brandAddress ?? this.brandAddress,
      brandWebsite: brandWebsite ?? this.brandWebsite,
      brandDescription: brandDescription ?? this.brandDescription,
      accountStatus: accountStatus ?? this.accountStatus,
      businessLicense: businessLicense ?? this.businessLicense,
      taxCode: taxCode ?? this.taxCode,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
    );
  }
}
