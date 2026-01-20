# Hướng dẫn cấu hình Firestore cho Hệ thống Thông báo

## 1. Cấu trúc Collection `notifications`

### Document Structure
```
notifications/{notificationId}
  - userId: string           // ID người nhận thông báo
  - type: string            // Loại thông báo: 'admin_message', 'new_post', 'support_message'
  - title: string           // Tiêu đề thông báo
  - message: string         // Nội dung thông báo
  - isRead: boolean         // Trạng thái đã đọc/chưa đọc
  - createdAt: timestamp    // Thời gian tạo
  - relatedId: string?      // ID của bài viết/tin nhắn liên quan (optional)
  - senderName: string?     // Tên người gửi (optional)
  - senderPhotoUrl: string? // Avatar người gửi (optional)
```

## 2. Firestore Indexes

Bạn cần tạo các composite indexes sau trong Firebase Console:

### Index 1: Query thông báo theo userId và sắp xếp theo createdAt
- Collection: `notifications`
- Fields:
  - userId: Ascending
  - createdAt: Descending
  
### Index 2: Đếm thông báo chưa đọc
- Collection: `notifications`
- Fields:
  - userId: Ascending
  - isRead: Ascending

**Cách tạo indexes:**
1. Vào Firebase Console: https://console.firebase.google.com/
2. Chọn project của bạn
3. Vào Firestore Database > Indexes
4. Click "Create Index"
5. Nhập các thông tin theo hướng dẫn trên

**Hoặc** chạy ứng dụng và Firestore sẽ tự động đề xuất tạo indexes khi query được thực thi.

## 3. Firestore Security Rules

Thêm rules sau vào file `firestore.rules`:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ... các rules khác ...
    
    // Rules cho notifications
    match /notifications/{notificationId} {
      // Cho phép user đọc thông báo của chính họ
      allow read: if request.auth != null && 
                     resource.data.userId == request.auth.uid;
      
      // Cho phép admin đọc tất cả thông báo
      allow read: if request.auth != null && 
                     get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'admin';
      
      // Cho phép tạo thông báo (từ Cloud Functions hoặc server)
      // Trong môi trường production, nên tạo thông báo từ Cloud Functions
      allow create: if request.auth != null;
      
      // Cho phép user cập nhật trạng thái đã đọc của thông báo của họ
      allow update: if request.auth != null && 
                       resource.data.userId == request.auth.uid &&
                       request.resource.data.diff(resource.data).affectedKeys().hasOnly(['isRead']);
      
      // Cho phép user xóa thông báo của họ
      allow delete: if request.auth != null && 
                       resource.data.userId == request.auth.uid;
      
      // Cho phép admin xóa bất kỳ thông báo nào
      allow delete: if request.auth != null && 
                       get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'admin';
    }
  }
}
```

## 4. Test Notifications

Sau khi setup xong, bạn có thể test bằng cách:

### Test 1: Admin gửi tin nhắn cho User
1. Đăng nhập với tài khoản admin
2. Vào màn hình Chat Admin
3. Gửi tin nhắn cho một user
4. Đăng nhập với tài khoản user đó
5. Kiểm tra icon chuông thông báo có badge đỏ không
6. Click vào chuông để xem thông báo

### Test 2: User gửi yêu cầu hỗ trợ
1. Đăng nhập với tài khoản user
2. Vào màn hình Help/Support
3. Gửi tin nhắn hỗ trợ
4. Đăng nhập với tài khoản admin
5. Kiểm tra icon chuông thông báo có badge đỏ không

### Test 3: Thông báo bài viết mới (cần implement thêm)
- Tính năng này đã được chuẩn bị trong NotificationService
- Bạn có thể gọi `notifyNewPost()` khi có bài viết mới được tạo

## 5. Troubleshooting

### Không nhận được thông báo?
1. Kiểm tra Firebase Console > Firestore > notifications collection
2. Xem log trong Debug Console (tìm "✅ Đã tạo thông báo")
3. Đảm bảo user đã đăng nhập và NotificationProvider.startListening() đã được gọi

### Badge không hiển thị?
1. Kiểm tra NotificationProvider đã được thêm vào main.dart chưa
2. Kiểm tra home_page.dart và admin_screen.dart đã wrap notification icon với Consumer<NotificationProvider>
3. Debug bằng cách print unreadCount

### Lỗi permissions?
1. Cập nhật Firestore Security Rules theo hướng dẫn ở mục 3
2. Đảm bảo user đã được xác thực (request.auth != null)
3. Kiểm tra userType trong collection users

## 6. Tối ưu hóa (Production)

### Sử dụng Cloud Functions
Trong production, nên tạo thông báo từ Cloud Functions thay vì từ client:

```javascript
// functions/index.js
exports.onNewAdminMessage = functions.firestore
  .document('supportChats/{chatId}/messages/{messageId}')
  .onCreate(async (snap, context) => {
    const message = snap.data();
    if (message.senderType === 'admin') {
      const { chatId } = context.params;
      // Tạo notification cho user
      await admin.firestore().collection('notifications').add({
        userId: chatId,
        type: 'admin_message',
        title: 'Tin nhắn từ Admin',
        message: message.text,
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        relatedId: chatId,
      });
    }
  });
```

### Push Notifications
Để gửi push notifications đến thiết bị:
1. Setup Firebase Cloud Messaging (FCM)
2. Lưu device tokens vào Firestore
3. Gửi push notification khi tạo notification document

### Cleanup cũ notifications
Nên xóa thông báo cũ hơn 30 ngày để giảm chi phí lưu trữ:

```javascript
// Cloud Function chạy định kỳ
exports.cleanupOldNotifications = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
    
    const snapshot = await admin.firestore()
      .collection('notifications')
      .where('createdAt', '<', thirtyDaysAgo)
      .get();
    
    const batch = admin.firestore().batch();
    snapshot.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();
  });
```
