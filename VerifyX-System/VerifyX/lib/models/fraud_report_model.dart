import 'package:cloud_firestore/cloud_firestore.dart';

/// Model cho báo cáo hàng giả
/// Cho phép user báo cáo sản phẩm nghi ngờ giả mạo
class FraudReportModel {
  final String id;
  final String reporterId; // User ID người báo cáo
  final String reporterName;
  final String reporterEmail;
  
  final String? productId; // Sản phẩm bị báo cáo (nếu có)
  final String? productName;
  final String? brandId; // Brand của sản phẩm
  final String? brandName;
  
  final String title; // Tiêu đề báo cáo
  final String description; // Mô tả chi tiết
  final List<String> imageUrls; // Ảnh chứng cứ
  
  final String? location; // Địa điểm phát hiện
  final double? latitude;
  final double? longitude;
  final String? storeName; // Tên cửa hàng (nếu có)
  
  final String status; // pending, investigating, verified, rejected, resolved
  final String? adminId; // Admin xử lý
  final String? adminName;
  final String? adminNotes; // Ghi chú của admin
  final DateTime? reviewedAt; // Thời gian xét duyệt
  
  final String severity; // low, medium, high, critical
  final bool notifiedBrand; // Đã thông báo brand chưa
  
  final DateTime createdAt;
  final DateTime updatedAt;

  FraudReportModel({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.reporterEmail,
    this.productId,
    this.productName,
    this.brandId,
    this.brandName,
    required this.title,
    required this.description,
    required this.imageUrls,
    this.location,
    this.latitude,
    this.longitude,
    this.storeName,
    required this.status,
    this.adminId,
    this.adminName,
    this.adminNotes,
    this.reviewedAt,
    required this.severity,
    this.notifiedBrand = false,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert to Firestore
  Map<String, dynamic> toMap() {
    return {
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reporterEmail': reporterEmail,
      'productId': productId,
      'productName': productName,
      'brandId': brandId,
      'brandName': brandName,
      'title': title,
      'description': description,
      'imageUrls': imageUrls,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'storeName': storeName,
      'status': status,
      'adminId': adminId,
      'adminName': adminName,
      'adminNotes': adminNotes,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'severity': severity,
      'notifiedBrand': notifiedBrand,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Create from Firestore
  factory FraudReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FraudReportModel(
      id: doc.id,
      reporterId: data['reporterId'] ?? '',
      reporterName: data['reporterName'] ?? '',
      reporterEmail: data['reporterEmail'] ?? '',
      productId: data['productId'],
      productName: data['productName'],
      brandId: data['brandId'],
      brandName: data['brandName'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      location: data['location'],
      latitude: data['latitude']?.toDouble(),
      longitude: data['longitude']?.toDouble(),
      storeName: data['storeName'],
      status: data['status'] ?? 'pending',
      adminId: data['adminId'],
      adminName: data['adminName'],
      adminNotes: data['adminNotes'],
      reviewedAt: data['reviewedAt'] != null 
          ? (data['reviewedAt'] as Timestamp).toDate() 
          : null,
      severity: data['severity'] ?? 'medium',
      notifiedBrand: data['notifiedBrand'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  FraudReportModel copyWith({
    String? id,
    String? reporterId,
    String? reporterName,
    String? reporterEmail,
    String? productId,
    String? productName,
    String? brandId,
    String? brandName,
    String? title,
    String? description,
    List<String>? imageUrls,
    String? location,
    double? latitude,
    double? longitude,
    String? storeName,
    String? status,
    String? adminId,
    String? adminName,
    String? adminNotes,
    DateTime? reviewedAt,
    String? severity,
    bool? notifiedBrand,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FraudReportModel(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      brandId: brandId ?? this.brandId,
      brandName: brandName ?? this.brandName,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrls: imageUrls ?? this.imageUrls,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      storeName: storeName ?? this.storeName,
      status: status ?? this.status,
      adminId: adminId ?? this.adminId,
      adminName: adminName ?? this.adminName,
      adminNotes: adminNotes ?? this.adminNotes,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      severity: severity ?? this.severity,
      notifiedBrand: notifiedBrand ?? this.notifiedBrand,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper methods
  String getStatusText() {
    switch (status) {
      case 'pending':
        return 'Chờ xử lý';
      case 'investigating':
        return 'Đang điều tra';
      case 'verified':
        return 'Đã xác minh';
      case 'rejected':
        return 'Từ chối';
      case 'resolved':
        return 'Đã giải quyết';
      default:
        return 'Không xác định';
    }
  }

  String getSeverityText() {
    switch (severity) {
      case 'low':
        return 'Thấp';
      case 'medium':
        return 'Trung bình';
      case 'high':
        return 'Cao';
      case 'critical':
        return 'Nghiêm trọng';
      default:
        return 'Trung bình';
    }
  }
}
