import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_model.dart';

/// Service xử lý các thao tác liên quan đến thông báo
class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _firestore.collection('notifications');

  /// Lắng nghe stream thông báo của user hiện tại
  Stream<List<NotificationModel>> listenToUserNotifications(String userId) {
    return _notificationsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50) // Giới hạn 50 thông báo gần nhất
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Đếm số thông báo chưa đọc
  Stream<int> getUnreadNotificationCount(String userId) {
    return _notificationsCollection
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Tạo thông báo mới
  Future<void> createNotification({
    required String userId,
    required String type,
    required String title,
    required String message,
    String? relatedId,
    String? senderName,
    String? senderPhotoUrl,
  }) async {
    try {
      await _notificationsCollection.add({
        'userId': userId,
        'type': type,
        'title': title,
        'message': message,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'relatedId': relatedId,
        'senderName': senderName,
        'senderPhotoUrl': senderPhotoUrl,
      });
      print('✅ Đã tạo thông báo cho user: $userId');
    } catch (e) {
      print('❌ Lỗi tạo thông báo: $e');
      rethrow;
    }
  }

  /// Đánh dấu một thông báo đã đọc
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationsCollection.doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      print('❌ Lỗi đánh dấu đã đọc: $e');
      rethrow;
    }
  }

  /// Đánh dấu tất cả thông báo đã đọc
  Future<void> markAllAsRead(String userId) async {
    try {
      final unreadDocs = await _notificationsCollection
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (var doc in unreadDocs.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      print('✅ Đã đánh dấu tất cả thông báo đã đọc');
    } catch (e) {
      print('❌ Lỗi đánh dấu tất cả đã đọc: $e');
      rethrow;
    }
  }

  /// Xóa một thông báo
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationsCollection.doc(notificationId).delete();
    } catch (e) {
      print('❌ Lỗi xóa thông báo: $e');
      rethrow;
    }
  }

  /// Xóa tất cả thông báo của user
  Future<void> deleteAllNotifications(String userId) async {
    try {
      final docs = await _notificationsCollection
          .where('userId', isEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      for (var doc in docs.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      print('✅ Đã xóa tất cả thông báo');
    } catch (e) {
      print('❌ Lỗi xóa tất cả thông báo: $e');
      rethrow;
    }
  }

  /// Tạo thông báo khi admin gửi tin nhắn cho user
  Future<void> notifyUserNewAdminMessage({
    required String userId,
    required String adminName,
    required String message,
    required String chatId,
  }) async {
    await createNotification(
      userId: userId,
      type: 'admin_message',
      title: 'Tin nhắn từ Admin',
      message: '$adminName: ${message.length > 50 ? message.substring(0, 50) + '...' : message}',
      relatedId: chatId,
      senderName: adminName,
    );
  }

  /// Tạo thông báo khi có bài viết mới
  Future<void> notifyNewPost({
    required String postId,
    required String authorName,
    required String content,
    required List<String> followerIds, // Danh sách user cần thông báo
  }) async {
    for (String followerId in followerIds) {
      await createNotification(
        userId: followerId,
        type: 'new_post',
        title: 'Bài viết mới',
        message: '$authorName vừa đăng bài mới: ${content.length > 50 ? content.substring(0, 50) + '...' : content}',
        relatedId: postId,
        senderName: authorName,
      );
    }
  }

  /// Tạo thông báo khi user gửi yêu cầu hỗ trợ
  Future<void> notifyAdminNewSupportMessage({
    required String userName,
    required String message,
    required String chatId,
  }) async {
    // Lấy danh sách admin
    final adminDocs = await _firestore
        .collection('users')
        .where('userType', isEqualTo: 'admin')
        .get();

    for (var adminDoc in adminDocs.docs) {
      await createNotification(
        userId: adminDoc.id,
        type: 'support_message',
        title: 'Yêu cầu hỗ trợ mới',
        message: '$userName: ${message.length > 50 ? message.substring(0, 50) + '...' : message}',
        relatedId: chatId,
        senderName: userName,
      );
    }
  }
}
