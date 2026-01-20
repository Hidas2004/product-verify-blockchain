# Hệ thống Thông báo - VerifyX

## Tổng quan

Hệ thống thông báo được thiết kế để cung cấp trải nghiệm tương tác tốt hơn giữa admin và user, cũng như thông báo về các hoạt động quan trọng trong ứng dụng.

## Tính năng

### 1. Thông báo cho User
- **Tin nhắn từ Admin**: Khi admin trả lời tin nhắn hỗ trợ
- **Bài viết mới**: Thông báo về bài viết mới từ brand/admin
- Badge đỏ hiển thị số lượng thông báo chưa đọc

### 2. Thông báo cho Admin
- **Yêu cầu hỗ trợ mới**: Khi user gửi tin nhắn hỗ trợ
- Badge đỏ hiển thị số lượng thông báo chưa đọc

### 3. Quản lý thông báo
- Xem danh sách thông báo theo thứ tự thời gian
- Đánh dấu đã đọc/chưa đọc
- Xóa thông báo (swipe to delete)
- Xóa tất cả thông báo
- Đánh dấu tất cả đã đọc
- Điều hướng đến nội dung liên quan khi click thông báo

## Cấu trúc Files

```
lib/
├── models/
│   └── notification_model.dart        # Model thông báo
├── services/
│   └── notification_service.dart      # Service xử lý Firestore operations
├── providers/
│   └── notification_provider.dart     # Provider quản lý state
├── screens/
│   └── notification/
│       └── notification_screen.dart   # Màn hình hiển thị thông báo
```

## Cách sử dụng

### 1. Setup (Đã tích hợp sẵn)

Hệ thống đã được tích hợp vào:
- ✅ `main.dart`: NotificationProvider đã được thêm vào MultiProvider
- ✅ `auth_wrapper.dart`: Tự động khởi động listening khi user đăng nhập
- ✅ `home_page.dart`: Icon chuông với badge cho user
- ✅ `admin_screen.dart`: Icon chuông với badge cho admin
- ✅ `menu_page.dart`: Menu item "Thông báo"
- ✅ `chat_service.dart`: Tự động tạo thông báo khi gửi/nhận tin nhắn

### 2. Tạo thông báo thủ công (nếu cần)

```dart
import 'package:verifyx/services/notification_service.dart';

final notificationService = NotificationService();

// Thông báo tin nhắn từ admin
await notificationService.notifyUserNewAdminMessage(
  userId: 'user_id',
  adminName: 'Admin Name',
  message: 'Nội dung tin nhắn',
  chatId: 'chat_id',
);

// Thông báo yêu cầu hỗ trợ từ user (cho admin)
await notificationService.notifyAdminNewSupportMessage(
  userName: 'User Name',
  message: 'Nội dung tin nhắn',
  chatId: 'chat_id',
);

// Thông báo bài viết mới
await notificationService.notifyNewPost(
  postId: 'post_id',
  authorName: 'Author Name',
  content: 'Nội dung bài viết',
  followerIds: ['user1_id', 'user2_id'], // Danh sách user cần thông báo
);
```

### 3. Truy cập thông báo từ Provider

```dart
import 'package:provider/provider.dart';
import 'package:verifyx/providers/notification_provider.dart';

// Trong widget
final notificationProvider = context.watch<NotificationProvider>();

// Lấy danh sách thông báo
final notifications = notificationProvider.notifications;

// Lấy số lượng thông báo chưa đọc
final unreadCount = notificationProvider.unreadCount;

// Đánh dấu đã đọc
await notificationProvider.markAsRead(notificationId);

// Đánh dấu tất cả đã đọc
await notificationProvider.markAllAsRead();

// Xóa thông báo
await notificationProvider.deleteNotification(notificationId);
```

## Loại thông báo

| Type | Mô tả | Icon | Màu |
|------|-------|------|-----|
| `admin_message` | Tin nhắn từ admin | support_agent | Blue |
| `support_message` | Yêu cầu hỗ trợ từ user | help_outline | Orange |
| `new_post` | Bài viết mới | article_outlined | Green |

## UI Components

### 1. Notification Badge
Badge màu đỏ hiển thị số lượng thông báo chưa đọc trên icon chuông.

```dart
Consumer<NotificationProvider>(
  builder: (context, notificationProvider, _) {
    final unreadCount = notificationProvider.unreadCount;
    return Stack(
      children: [
        IconButton(
          icon: Icon(Icons.notifications_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NotificationScreen()),
          ),
        ),
        if (unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Badge(count: unreadCount),
          ),
      ],
    );
  },
)
```

### 2. Notification Item
- Icon thể hiện loại thông báo
- Tiêu đề và nội dung
- Thời gian (format: "2 giờ trước", "1 ngày trước")
- Chấm đỏ nếu chưa đọc
- Nền xanh nhạt nếu chưa đọc
- Swipe to delete

### 3. Empty State
Hiển thị khi chưa có thông báo với icon và message thân thiện.

## Firestore Structure

```
notifications/
  {notificationId}/
    - userId: string
    - type: string
    - title: string
    - message: string
    - isRead: boolean
    - createdAt: timestamp
    - relatedId: string (optional)
    - senderName: string (optional)
    - senderPhotoUrl: string (optional)
```

## Điều hướng

Khi click vào thông báo, ứng dụng sẽ tự động điều hướng đến nội dung liên quan:

- `admin_message` → HelpScreen (màn hình chat với admin)
- `support_message` → AdminChatDetailScreen (admin xem chi tiết chat)
- `new_post` → PostDetailScreen (xem chi tiết bài viết)

## Performance

### Tối ưu hóa
- Giới hạn 50 thông báo mới nhất
- Real-time updates với Firestore snapshots
- Lazy loading danh sách thông báo
- Badge cập nhật real-time

### Best Practices
- Sử dụng Cloud Functions để tạo thông báo (production)
- Cleanup thông báo cũ hơn 30 ngày
- Implement push notifications cho mobile
- Cache notification count locally

## Testing

### Test Cases
1. ✅ Admin gửi tin nhắn → User nhận thông báo
2. ✅ User gửi yêu cầu hỗ trợ → Admin nhận thông báo
3. ✅ Click thông báo → Điều hướng đúng màn hình
4. ✅ Đánh dấu đã đọc → Badge giảm
5. ✅ Xóa thông báo → Notification biến mất
6. ✅ Swipe to delete → Notification bị xóa

### Debug Tips
```dart
// Kiểm tra số lượng thông báo
print('Unread count: ${notificationProvider.unreadCount}');

// Kiểm tra danh sách thông báo
notificationProvider.notifications.forEach((notif) {
  print('Notification: ${notif.title} - Read: ${notif.isRead}');
});

// Xem Firestore logs
// Firebase Console > Firestore > notifications collection
```

## Troubleshooting

### Không nhận được thông báo?
1. Kiểm tra Firestore rules
2. Kiểm tra NotificationProvider đã startListening() chưa
3. Xem Firebase Console > Firestore > notifications
4. Kiểm tra console logs

### Badge không hiển thị?
1. Kiểm tra NotificationProvider trong main.dart
2. Đảm bảo Consumer<NotificationProvider> được wrap đúng
3. Debug unreadCount value

### Lỗi khi tạo thông báo?
1. Kiểm tra Firestore permissions
2. Kiểm tra internet connection
3. Xem error logs trong console

## Future Enhancements

- [ ] Push notifications (FCM)
- [ ] In-app notification popup
- [ ] Notification categories/filters
- [ ] Rich notifications với images
- [ ] Notification preferences
- [ ] Mark multiple as read
- [ ] Search notifications
- [ ] Archive notifications

## Dependencies

```yaml
dependencies:
  firebase_core: ^4.2.0
  cloud_firestore: ^6.0.3
  firebase_auth: ^6.1.1
  provider: ^6.1.2
  timeago: ^3.7.0
```

## Tài liệu liên quan

- [NOTIFICATION_SETUP.md](./NOTIFICATION_SETUP.md) - Hướng dẫn cấu hình Firestore
- [Firebase Documentation](https://firebase.google.com/docs/firestore)
- [Provider Package](https://pub.dev/packages/provider)
