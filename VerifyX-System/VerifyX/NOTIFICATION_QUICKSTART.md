# Hệ thống Thông báo - Hướng dẫn Nhanh

## ✅ Đã hoàn thành

### 1. Files đã tạo
```
lib/
├── models/notification_model.dart
├── services/notification_service.dart
├── providers/notification_provider.dart
└── screens/notification/notification_screen.dart
```

### 2. Files đã cập nhật
- ✅ `lib/models/models.dart` - Export notification_model
- ✅ `lib/services/services.dart` - Export notification_service
- ✅ `lib/providers/providers.dart` - Export notification_provider
- ✅ `lib/main.dart` - Thêm NotificationProvider
- ✅ `lib/core/auth/auth_wrapper.dart` - Khởi động listening
- ✅ `lib/services/chat_service.dart` - Tích hợp tạo thông báo
- ✅ `lib/screens/home/pages/home_page.dart` - Badge thông báo cho user
- ✅ `lib/screens/admin/admin_screen.dart` - Badge thông báo cho admin
- ✅ `lib/screens/home/pages/menu_page.dart` - Menu item thông báo
- ✅ `pubspec.yaml` - Thêm package timeago

### 3. Tài liệu
- ✅ `NOTIFICATION_SETUP.md` - Hướng dẫn cấu hình Firestore
- ✅ `NOTIFICATION_SYSTEM.md` - Tài liệu hệ thống chi tiết

## 🚀 Sử dụng ngay

### Cho User:
1. Nhấn vào icon chuông ở góc trên bên phải màn hình Home
2. Xem danh sách thông báo
3. Nhấn vào thông báo để xem chi tiết
4. Vuốt sang trái để xóa thông báo

### Cho Admin:
1. Nhấn vào icon chuông ở header admin panel
2. Xem danh sách yêu cầu hỗ trợ mới
3. Nhấn vào thông báo để vào chat với user

## ⚙️ Cấu hình Firestore (BẮT BUỘC)

### Bước 1: Tạo Indexes
Vào Firebase Console và tạo 2 indexes:

**Index 1:**
- Collection: `notifications`
- Fields: `userId` (Ascending) + `createdAt` (Descending)

**Index 2:**
- Collection: `notifications`  
- Fields: `userId` (Ascending) + `isRead` (Ascending)

**Hoặc** chạy app và Firestore sẽ tự đề xuất tạo indexes.

### Bước 2: Cập nhật Security Rules
Thêm vào `firestore.rules`:

```javascript
match /notifications/{notificationId} {
  allow read: if request.auth != null && 
                 resource.data.userId == request.auth.uid;
  
  allow read: if request.auth != null && 
                 get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'admin';
  
  allow create: if request.auth != null;
  
  allow update: if request.auth != null && 
                   resource.data.userId == request.auth.uid &&
                   request.resource.data.diff(resource.data).affectedKeys().hasOnly(['isRead']);
  
  allow delete: if request.auth != null && 
                   resource.data.userId == request.auth.uid;
}
```

## 🧪 Test

### Test 1: Thông báo Admin → User
1. Đăng nhập admin
2. Vào Admin Chat
3. Gửi tin nhắn cho user
4. Đăng xuất và đăng nhập user
5. ✅ Kiểm tra icon chuông có badge đỏ

### Test 2: Thông báo User → Admin  
1. Đăng nhập user
2. Vào Help/Support
3. Gửi tin nhắn
4. Đăng xuất và đăng nhập admin
5. ✅ Kiểm tra icon chuông có badge đỏ

## 📋 Checklist triển khai

- [x] Tạo models, services, providers
- [x] Tạo UI notification screen
- [x] Tích hợp vào chat service
- [x] Thêm badge vào home & admin
- [x] Cài đặt package timeago
- [ ] **Tạo Firestore indexes** ⚠️ BẮT BUỘC
- [ ] **Cập nhật security rules** ⚠️ BẮT BUỘC
- [ ] Test thông báo end-to-end

## 🔍 Debug

### Kiểm tra thông báo đã được tạo:
```
Firebase Console > Firestore > notifications collection
```

### Xem logs trong app:
```dart
print('Unread count: ${context.read<NotificationProvider>().unreadCount}');
```

### Thông báo không hiện?
1. Kiểm tra Firestore rules
2. Kiểm tra indexes đã tạo chưa
3. Xem Firebase Console có lỗi không
4. Kiểm tra NotificationProvider đã startListening()

## 📞 Hỗ trợ

Nếu gặp vấn đề:
1. Đọc `NOTIFICATION_SETUP.md` - Chi tiết cấu hình
2. Đọc `NOTIFICATION_SYSTEM.md` - Tài liệu API
3. Kiểm tra Firebase Console logs
4. Xem console logs trong VS Code

---

**Lưu ý quan trọng:** 
- ⚠️ Phải tạo Firestore indexes trước khi test
- ⚠️ Phải cập nhật security rules
- ✅ Package timeago đã được cài đặt sẵn
- ✅ Code đã tích hợp hoàn chỉnh
