# Hướng dẫn Deploy Firestore Indexes

## Vấn đề
Query phức tạp trong Firestore cần composite index. Ví dụ:
```dart
.where('productId', isEqualTo: productId)
.where('verifiedAt', isGreaterThan: last24h)
.orderBy('verifiedAt', descending: false)
```

## Cách Deploy

### Cách 1: Firebase CLI (Khuyến nghị)
```bash
# Cài Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Khởi tạo project (chọn Firestore)
cd VerifyX
firebase init firestore

# Deploy indexes
firebase deploy --only firestore:indexes
```

### Cách 2: Tự động qua lỗi
1. Chạy app và thực hiện query
2. Console sẽ hiện link tạo index
3. Click vào link và tạo trên Firebase Console

### Cách 3: Firebase Console thủ công
1. Vào Firebase Console → Firestore → Indexes
2. Tạo từng composite index theo file `firestore.indexes.json`

## Danh sách Index cần tạo

| Collection | Fields | Order |
|------------|--------|-------|
| verifications | productId (ASC), verifiedAt (ASC) | ✅ |
| verifications | productId (ASC), verifiedAt (DESC) | ✅ |
| verifications | userId (ASC), verifiedAt (DESC) | ✅ |
| verifications | brandId (ASC), verifiedAt (DESC) | ✅ |
| products | brandId (ASC), createdAt (DESC) | ✅ |
| batches | brandId (ASC), createdAt (DESC) | ✅ |

## Kiểm tra
```bash
firebase firestore:indexes
```
