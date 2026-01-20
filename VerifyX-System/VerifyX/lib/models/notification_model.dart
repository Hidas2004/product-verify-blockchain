import 'package:cloud_firestore/cloud_firestore.dart';

/// Model đại diện cho một thông báo trong hệ thống
class NotificationModel {
  final String id;
  final String userId; // Người nhận thông báo
  final String type; // 'new_message', 'new_post', 'admin_message', 'support_message'
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? relatedId; // ID của tin nhắn, bài viết liên quan
  final String? senderName; // Tên người gửi
  final String? senderPhotoUrl; // Avatar người gửi

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.isRead = false,
    required this.createdAt,
    this.relatedId,
    this.senderName,
    this.senderPhotoUrl,
  });

  /// Tạo NotificationModel từ Firestore document
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: data['type'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      relatedId: data['relatedId'],
      senderName: data['senderName'],
      senderPhotoUrl: data['senderPhotoUrl'],
    );
  }

  /// Chuyển NotificationModel thành Map để lưu vào Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'title': title,
      'message': message,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
      'relatedId': relatedId,
      'senderName': senderName,
      'senderPhotoUrl': senderPhotoUrl,
    };
  }

  /// Tạo bản sao với các thuộc tính được cập nhật
  NotificationModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    String? relatedId,
    String? senderName,
    String? senderPhotoUrl,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      relatedId: relatedId ?? this.relatedId,
      senderName: senderName ?? this.senderName,
      senderPhotoUrl: senderPhotoUrl ?? this.senderPhotoUrl,
    );
  }
}
