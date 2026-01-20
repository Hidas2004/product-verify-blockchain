import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/fraud_report_model.dart';
import 'notification_service.dart';

class FraudReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();

  /// Tạo báo cáo hàng giả mới
  Future<String> createReport({
    required String title,
    required String description,
    required List<String> imageUrls,
    String? productId,
    String? productName,
    String? brandId,
    String? brandName,
    String? location,
    double? latitude,
    double? longitude,
    String? storeName,
    String severity = 'medium',
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      // Lấy thông tin user
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};

      final report = FraudReportModel(
        id: '',
        reporterId: user.uid,
        reporterName: userData['displayName'] ?? user.displayName ?? 'Anonymous',
        reporterEmail: user.email ?? '',
        productId: productId,
        productName: productName,
        brandId: brandId,
        brandName: brandName,
        title: title,
        description: description,
        imageUrls: imageUrls,
        location: location,
        latitude: latitude,
        longitude: longitude,
        storeName: storeName,
        status: 'pending',
        severity: severity,
        notifiedBrand: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final docRef = await _firestore.collection('fraudReports').add(report.toMap());
      
      // Thông báo cho admin
      await _notifyAdminsNewReport(docRef.id, title);

      debugPrint('✅ Fraud report created: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error creating fraud report: $e');
      rethrow;
    }
  }

  /// Lấy tất cả báo cáo (Admin)
  Stream<List<FraudReportModel>> getAllReports({String? status}) {
    Query query = _firestore.collection('fraudReports');
    
    if (status != null && status != 'all') {
      query = query.where('status', isEqualTo: status);
    }

    return query.snapshots().map((snapshot) {
      final reports = snapshot.docs.map((doc) => FraudReportModel.fromFirestore(doc)).toList();
      // Client-side sorting to avoid Firestore index requirement
      reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reports;
    });
  }

  /// Lấy báo cáo của user
  Stream<List<FraudReportModel>> getUserReports(String userId) {
    return _firestore
        .collection('fraudReports')
        .where('reporterId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => FraudReportModel.fromFirestore(doc)).toList();
    });
  }

  /// Lấy báo cáo liên quan đến brand
  Stream<List<FraudReportModel>> getBrandReports(String brandId) {
    return _firestore
        .collection('fraudReports')
        .where('brandId', isEqualTo: brandId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => FraudReportModel.fromFirestore(doc)).toList();
    });
  }

  /// Lấy chi tiết báo cáo
  Future<FraudReportModel?> getReportById(String reportId) async {
    try {
      final doc = await _firestore.collection('fraudReports').doc(reportId).get();
      if (doc.exists) {
        return FraudReportModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint('❌ Error getting report: $e');
      return null;
    }
  }

  /// Cập nhật trạng thái báo cáo (Admin)
  Future<void> updateReportStatus({
    required String reportId,
    required String status,
    String? adminNotes,
    String? severity,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};

      final updateData = {
        'status': status,
        'adminId': user.uid,
        'adminName': userData['displayName'] ?? user.displayName ?? 'Admin',
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (adminNotes != null) {
        updateData['adminNotes'] = adminNotes;
      }

      if (severity != null) {
        updateData['severity'] = severity;
      }

      await _firestore.collection('fraudReports').doc(reportId).update(updateData);

      // Nếu verified, thông báo brand
      if (status == 'verified') {
        final report = await getReportById(reportId);
        if (report != null && report.brandId != null && !report.notifiedBrand) {
          await _notifyBrandVerifiedReport(report);
          await _firestore.collection('fraudReports').doc(reportId).update({
            'notifiedBrand': true,
          });
        }
      }

      // Thông báo user về cập nhật
      final report = await getReportById(reportId);
      if (report != null) {
        await _notifyUserReportUpdate(report, status);
      }

      debugPrint('✅ Report status updated: $reportId -> $status');
    } catch (e) {
      debugPrint('❌ Error updating report status: $e');
      rethrow;
    }
  }

  /// Thêm ghi chú admin
  Future<void> addAdminNote(String reportId, String note) async {
    try {
      await _firestore.collection('fraudReports').doc(reportId).update({
        'adminNotes': note,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('✅ Admin note added to report: $reportId');
    } catch (e) {
      debugPrint('❌ Error adding admin note: $e');
      rethrow;
    }
  }

  /// Xóa báo cáo (Admin only)
  Future<void> deleteReport(String reportId) async {
    try {
      await _firestore.collection('fraudReports').doc(reportId).delete();
      debugPrint('✅ Report deleted: $reportId');
    } catch (e) {
      debugPrint('❌ Error deleting report: $e');
      rethrow;
    }
  }

  /// Thống kê báo cáo
  Future<Map<String, int>> getReportStatistics() async {
    try {
      final allReports = await _firestore.collection('fraudReports').get();
      
      int total = allReports.docs.length;
      int pending = 0;
      int investigating = 0;
      int verified = 0;
      int rejected = 0;
      int resolved = 0;

      for (var doc in allReports.docs) {
        final status = doc.data()['status'] ?? 'pending';
        switch (status) {
          case 'pending':
            pending++;
            break;
          case 'investigating':
            investigating++;
            break;
          case 'verified':
            verified++;
            break;
          case 'rejected':
            rejected++;
            break;
          case 'resolved':
            resolved++;
            break;
        }
      }

      return {
        'total': total,
        'pending': pending,
        'investigating': investigating,
        'verified': verified,
        'rejected': rejected,
        'resolved': resolved,
      };
    } catch (e) {
      debugPrint('❌ Error getting statistics: $e');
      return {
        'total': 0,
        'pending': 0,
        'investigating': 0,
        'verified': 0,
        'rejected': 0,
        'resolved': 0,
      };
    }
  }

  /// Thông báo admins về báo cáo mới
  Future<void> _notifyAdminsNewReport(String reportId, String title) async {
    try {
      final admins = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'admin')
          .get();

      for (var admin in admins.docs) {
        await _notificationService.createNotification(
          userId: admin.id,
          type: 'fraud_report',
          title: '🚨 Báo cáo hàng giả mới',
          message: title,
          relatedId: reportId,
        );
      }
    } catch (e) {
      debugPrint('Error notifying admins: $e');
    }
  }

  /// Thông báo brand về báo cáo đã xác minh
  Future<void> _notifyBrandVerifiedReport(FraudReportModel report) async {
    try {
      if (report.brandId == null) return;

      await _notificationService.createNotification(
        userId: report.brandId!,
        type: 'fraud_verified',
        title: '⚠️ Phát hiện hàng giả',
        message: 'Sản phẩm ${report.productName ?? "của bạn"} đã được xác minh là hàng giả',
        relatedId: report.id,
      );
    } catch (e) {
      debugPrint('Error notifying brand: $e');
    }
  }

  /// Thông báo user về cập nhật báo cáo
  Future<void> _notifyUserReportUpdate(FraudReportModel report, String newStatus) async {
    try {
      String message = '';
      switch (newStatus) {
        case 'investigating':
          message = 'Báo cáo của bạn đang được điều tra';
          break;
        case 'verified':
          message = 'Báo cáo của bạn đã được xác minh';
          break;
        case 'rejected':
          message = 'Báo cáo của bạn đã bị từ chối';
          break;
        case 'resolved':
          message = 'Báo cáo của bạn đã được giải quyết';
          break;
        default:
          message = 'Báo cáo của bạn đã được cập nhật';
      }

      await _notificationService.createNotification(
        userId: report.reporterId,
        type: 'report_update',
        title: 'Cập nhật báo cáo',
        message: message,
        relatedId: report.id,
      );
    } catch (e) {
      debugPrint('Error notifying user: $e');
    }
  }
}
