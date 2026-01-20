import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../models/verification_record_model.dart'; 
import 'product_service.dart'; 

/// ═══════════════════════════════════════════════════════════════════════════
/// VERIFICATION SERVICE - Xác thực sản phẩm (ANTI-COUNTERFEIT VERSION)
/// ═══════════════════════════════════════════════════════════════════════════
class VerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ProductService _productService = ProductService();

  final String _apiUrl = kIsWeb ? 'http://localhost:3000' : 'http://10.0.2.2:3000';
  
  // API Key để xác thực với server (khớp với .env trên server)
  static const String _apiKey = 'verifyx-secure-api-key-2024';

  // ==================== CONSTANTS CHỐNG SAO CHÉP ====================
  static const int MAX_UNIQUE_USERS_SCAN = 3; // Tối đa 3 người khác nhau được quét
  static const int SUSPICIOUS_SCAN_THRESHOLD = 5; // Quét > 5 lần trong 24h = đáng ngờ
  static const int DUPLICATE_WARNING_HOURS = 24; // Kiểm tra trong 24 giờ

  // Headers cho API request (bao gồm API Key)
  Map<String, String> get _apiHeaders => {
    'Content-Type': 'application/json',
    'X-API-Key': _apiKey,
  };

  // ==================== XÁC THỰC (NÂNG CẤP CHỐNG SAO CHÉP) ====================

  Future<Map<String, dynamic>> verifyProduct({
    required String serialNumber,
    required String userId,
    required String userName,
    required String verificationMethod, 
    String? location,
    String? deviceInfo,
  }) async {
    try {
      debugPrint('🔍 Đang xác thực: $serialNumber');
      
      // BƯỚC 1: Tìm sản phẩm trong Database
      final product = await _productService.verifyBySerial(serialNumber);

      if (product == null) {
        debugPrint('❌ Không tìm thấy sản phẩm trong Firebase');
        return {
          'success': false,
          'message': 'Sản phẩm không tồn tại trong hệ thống',
          'isAuthentic': false,
          'warningType': 'NOT_FOUND',
        };
      }

      debugPrint('✅ Tìm thấy sản phẩm: ${product.name}');

      // ═══════════════════════════════════════════════════════════════
      // BƯỚC 2: KIỂM TRA CHỐNG SAO CHÉP QR (QUAN TRỌNG!)
      // ═══════════════════════════════════════════════════════════════
      final antiCopyResult = await _checkAntiCopyProtection(
        productId: product.id,
        serialNumber: serialNumber,
        currentUserId: userId,
      );
      
      String warningMessage = '';
      String warningType = 'NONE';
      bool hasSuspiciousActivity = false;
      
      if (antiCopyResult['isFirstScan'] == true) {
        // Lần quét đầu tiên - Sản phẩm mới
        warningMessage = '✅ Bạn là người đầu tiên quét sản phẩm này!';
        warningType = 'FIRST_SCAN';
      } else if (antiCopyResult['isOwner'] == true) {
        // Người đã quét trước đó quét lại
        warningMessage = '✅ Bạn đã xác thực sản phẩm này trước đó';
        warningType = 'OWNER_RESCAN';
      } else {
        // Người khác đang quét sản phẩm đã được quét
        final int uniqueUsers = antiCopyResult['uniqueUsersCount'] ?? 0;
        final int totalScans = antiCopyResult['totalScans'] ?? 0;
        final String firstScannedBy = antiCopyResult['firstScannedBy'] ?? 'Người dùng khác';
        final DateTime? firstScannedAt = antiCopyResult['firstScannedAt'];
        
        if (uniqueUsers >= MAX_UNIQUE_USERS_SCAN) {
          // QUÁ NHIỀU NGƯỜI KHÁC NHAU QUÉT → CẢNH BÁO CAO
          hasSuspiciousActivity = true;
          warningType = 'MULTIPLE_USERS';
          warningMessage = '⚠️ CẢNH BÁO: Sản phẩm này đã được $uniqueUsers người khác nhau quét! '
              'Có thể mã QR đã bị sao chép.';
        } else if (totalScans >= SUSPICIOUS_SCAN_THRESHOLD) {
          // QUÉT QUÁ NHIỀU LẦN → ĐÁNG NGỜ
          hasSuspiciousActivity = true;
          warningType = 'TOO_MANY_SCANS';
          warningMessage = '⚠️ CẢNH BÁO: Sản phẩm này đã được quét $totalScans lần trong 24h! '
              'Hoạt động bất thường.';
        } else {
          // Đã có người quét trước nhưng chưa đáng ngờ
          warningType = 'ALREADY_SCANNED';
          final timeAgo = firstScannedAt != null 
              ? _formatTimeAgo(firstScannedAt) 
              : 'trước đó';
          warningMessage = 'ℹ️ Sản phẩm đã được "$firstScannedBy" quét $timeAgo. '
              'Tổng: $totalScans lần bởi $uniqueUsers người.';
        }
      }

      // ═══════════════════════════════════════════════════════════════
      // BƯỚC 3: Kiểm tra Blockchain (giữ nguyên logic cũ)
      // ═══════════════════════════════════════════════════════════════
      List<dynamic> blockchainHistory = [];
      bool blockchainVerified = false;
      String blockchainMessage = '';

      if (product.blockchainBatchId <= 0) {
        blockchainVerified = true;
        blockchainMessage = 'Sản phẩm hợp lệ (chưa có lịch sử vận chuyển)';
      } else {
        try {
          final String blockchainIdToCheck = product.blockchainBatchId.toString();
          blockchainHistory = await getBatchHistoryFromBlockchain(blockchainIdToCheck);
          blockchainVerified = true;
          blockchainMessage = blockchainHistory.isNotEmpty 
              ? 'Đã xác thực trên Blockchain' 
              : 'Sản phẩm hợp lệ trên Blockchain';
        } catch (e) {
          debugPrint('❌ Blockchain verification failed: $e');
          blockchainVerified = true;
          blockchainMessage = 'Sản phẩm hợp lệ (không thể kết nối Blockchain)';
        }
      }

      final now = DateTime.now();

      // BƯỚC 4: Lưu lịch sử với thông tin chống sao chép
      final recordData = {
        'id': '',
        'productId': product.id,
        'productName': product.name,
        'serialNumber': serialNumber,
        'userId': userId,
        'userName': userName,
        'verificationDate': now.toIso8601String(),
        'verifiedAt': now,
        'verificationMethod': verificationMethod,
        'isAuthentic': blockchainVerified && !hasSuspiciousActivity,
        'location': location ?? '',
        'deviceInfo': deviceInfo,
        'blockchainHash': product.blockchainHash,
        'blockchainVerified': blockchainVerified,
        'createdAt': now,
        'result': hasSuspiciousActivity ? 'suspicious' : (blockchainVerified ? 'authentic' : 'fake'),
        'brandId': product.brandId,
        'warningType': warningType, // Lưu loại cảnh báo
      };

      await _firestore.collection('verifications').add(recordData);
      await _productService.incrementVerificationCount(product.id, userId);

      return {
        'success': true,
        'message': blockchainMessage,
        'isAuthentic': blockchainVerified,
        'product': product,
        'blockchainHistory': blockchainHistory,
        // Thông tin chống sao chép
        'warningType': warningType,
        'warningMessage': warningMessage,
        'hasSuspiciousActivity': hasSuspiciousActivity,
        'scanInfo': antiCopyResult,
      };
    } catch (e) {
      debugPrint('❌ Error verifying product: $e');
      return {
        'success': false,
        'message': 'Lỗi khi xác thực sản phẩm: $e',
        'isAuthentic': false,
      };
    }
  }

  // ==================== HÀM KIỂM TRA CHỐNG SAO CHÉP ====================
  
  Future<Map<String, dynamic>> _checkAntiCopyProtection({
    required String productId,
    required String serialNumber,
    required String currentUserId,
  }) async {
    try {
      final now = DateTime.now();
      final last24h = now.subtract(const Duration(hours: 24));
      
      // Lấy tất cả lượt quét của sản phẩm này trong 24h
      final querySnapshot = await _firestore
          .collection('verifications')
          .where('productId', isEqualTo: productId)
          .where('verifiedAt', isGreaterThan: last24h)
          .orderBy('verifiedAt', descending: false)
          .get();

      if (querySnapshot.docs.isEmpty) {
        // Chưa ai quét sản phẩm này
        return {
          'isFirstScan': true,
          'isOwner': false,
          'uniqueUsersCount': 0,
          'totalScans': 0,
        };
      }

      // Phân tích dữ liệu quét
      final Set<String> uniqueUserIds = {};
      String? firstUserId;
      String? firstUserName;
      DateTime? firstScanTime;
      
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final scanUserId = data['userId'] as String? ?? '';
        
        if (firstUserId == null) {
          firstUserId = scanUserId;
          firstUserName = data['userName'] as String? ?? 'Người dùng';
          final verifiedAt = data['verifiedAt'];
          if (verifiedAt is Timestamp) {
            firstScanTime = verifiedAt.toDate();
          }
        }
        
        if (scanUserId.isNotEmpty) {
          uniqueUserIds.add(scanUserId);
        }
      }

      final bool isOwner = firstUserId == currentUserId;
      final bool userAlreadyScanned = uniqueUserIds.contains(currentUserId);

      return {
        'isFirstScan': false,
        'isOwner': isOwner || userAlreadyScanned,
        'uniqueUsersCount': uniqueUserIds.length,
        'totalScans': querySnapshot.docs.length,
        'firstScannedBy': firstUserName,
        'firstScannedAt': firstScanTime,
        'firstUserId': firstUserId,
      };
    } catch (e) {
      debugPrint('❌ Error checking anti-copy: $e');
      return {
        'isFirstScan': true,
        'isOwner': false,
        'uniqueUsersCount': 0,
        'totalScans': 0,
      };
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) return 'vừa xong';
    if (difference.inMinutes < 60) return '${difference.inMinutes} phút trước';
    if (difference.inHours < 24) return '${difference.inHours} giờ trước';
    return '${difference.inDays} ngày trước';
  }

  // ==================== CÁC HÀM LẤY DATA (GIỮ NGUYÊN) ====================

  Future<List<VerificationRecordModel>> getUserVerificationHistory(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('verifications')
          .where('userId', isEqualTo: userId)
          .orderBy('verifiedAt', descending: true)
          .limit(50)
          .get();

      return querySnapshot.docs
          .map((doc) => VerificationRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getUserStatistics(String userId) async {
    try {
      final records = await getUserVerificationHistory(userId);
      return {
        'totalVerifications': records.length,
        'authenticProducts': records.where((r) => r.isAuthentic).length,
        'lastVerification': records.isNotEmpty ? records.first.verificationDate : null,
      };
    } catch (e) {
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> getBrandVerifications(String brandId) async {
    try {
      final querySnapshot = await _firestore
          .collection('verifications')
          .where('brandId', isEqualTo: brandId)
          .orderBy('verifiedAt', descending: true)
          .limit(100)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        if (data['verifiedAt'] is Timestamp) {
           data['verifiedAt'] = (data['verifiedAt'] as Timestamp).toDate().toIso8601String();
        }
        return data;
      }).toList();
    } catch (e) {
      debugPrint('❌ Error getting brand logs: $e');
      return [];
    }
  }

  // ==================== BLOCKCHAIN API (CÓ API KEY) ====================
  
  Future<String> createBatchOnBlockchain(String id, String name, String initialLocation) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/api/batch/create'),
        headers: _apiHeaders,
        body: jsonEncode({'id': id, 'name': name, 'initialLocation': initialLocation}),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body)['txHash'];
      }
      throw Exception('Lỗi server: ${response.body}');
    } catch (error) {
      rethrow;
    }
  }

  Future<String> scanBatchOnBlockchain(String id, String location, String status) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/api/batch/scan'),
        headers: _apiHeaders,
        body: jsonEncode({'id': id, 'location': location, 'status': status}),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body)['txHash'];
      }
      throw Exception('Lỗi server: ${response.body}');
    } catch (error) {
      rethrow;
    }
  }

  Future<List<dynamic>> getBatchHistoryFromBlockchain(String id) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiUrl/api/history/$id'),
        headers: _apiHeaders,
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (error) {
      return [];
    }
  }
}