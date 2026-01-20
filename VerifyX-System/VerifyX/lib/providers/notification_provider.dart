import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/notification_model.dart';
import '../services/notification_service.dart';

/// Provider quản lý state của thông báo
class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  /// Bắt đầu lắng nghe thông báo
  void startListening() {
    final user = _auth.currentUser;
    if (user == null) return;

    // Lắng nghe danh sách thông báo
    _notificationService.listenToUserNotifications(user.uid).listen((notifications) {
      _notifications = notifications;
      notifyListeners();
    });

    // Lắng nghe số lượng thông báo chưa đọc
    _notificationService.getUnreadNotificationCount(user.uid).listen((count) {
      _unreadCount = count;
      notifyListeners();
    });
  }

  /// Đánh dấu một thông báo đã đọc
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationService.markAsRead(notificationId);
    } catch (e) {
      print('❌ Lỗi đánh dấu đã đọc: $e');
    }
  }

  /// Đánh dấu tất cả thông báo đã đọc
  Future<void> markAllAsRead() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _notificationService.markAllAsRead(user.uid);
    } catch (e) {
      print('❌ Lỗi đánh dấu tất cả đã đọc: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Xóa một thông báo
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);
    } catch (e) {
      print('❌ Lỗi xóa thông báo: $e');
    }
  }

  /// Xóa tất cả thông báo
  Future<void> deleteAllNotifications() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _notificationService.deleteAllNotifications(user.uid);
    } catch (e) {
      print('❌ Lỗi xóa tất cả thông báo: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
