# 🚨 HỆ THỐNG BÁO CÁO HÀNG GIẢ

## 📋 TỔNG QUAN

Hệ thống báo cáo hàng giả hoàn chỉnh cho 3 bên: **User**, **Admin**, và **Brand**.

---

## 🏗️ KIẾN TRÚC HỆ THỐNG

### 1. **Model & Service**

#### `FraudReportModel` (`lib/models/fraud_report_model.dart`)
- Chứa tất cả thông tin báo cáo
- **Fields quan trọng:**
  - `reporterId`, `reporterName`, `reporterEmail`: Người báo cáo
  - `productId`, `productName`, `brandId`, `brandName`: Sản phẩm
  - `title`, `description`: Nội dung
  - `imageUrls[]`: Ảnh chứng cứ
  - `location`, `latitude`, `longitude`, `storeName`: Vị trí
  - `status`: pending, investigating, verified, rejected, resolved
  - `severity`: low, medium, high, critical
  - `adminNotes`: Ghi chú admin
  - `notifiedBrand`: Đã thông báo brand chưa

#### `FraudReportService` (`lib/services/fraud_report_service.dart`)
**Methods:**
- `createReport()`: User tạo báo cáo mới
- `getAllReports(status)`: Admin lấy tất cả reports
- `getUserReports(userId)`: User xem reports của mình
- `getBrandReports(brandId)`: Brand xem reports liên quan
- `updateReportStatus()`: Admin cập nhật trạng thái
- `addAdminNote()`: Admin thêm ghi chú
- `deleteReport()`: Admin xóa report

**Tự động:**
- Thông báo Admin khi có report mới
- Thông báo Brand khi report được xác minh
- Thông báo User khi report có cập nhật

---

## 👥 CHỨC NĂNG THEO ROLE

### **1. USER (Consumer)**

#### **Tạo báo cáo** (`CreateFraudReportScreen`)
**Path:** `lib/screens/user/fraud_report/create_fraud_report_screen.dart`

**Tính năng:**
- ✅ Nhập tiêu đề, mô tả chi tiết
- ✅ Upload tối đa 5 ảnh chứng cứ
- ✅ Chọn mức độ nghiêm trọng (low/medium/high/critical)
- ✅ Tự động lấy GPS location
- ✅ Nhập tên cửa hàng (optional)
- ✅ Tự động gắn productId/brandId nếu quét từ sản phẩm

#### **Xem lịch sử** (`UserReportsScreen`)
**Path:** `lib/screens/user/fraud_report/user_reports_screen.dart`

**Hiển thị:**
- ✅ Danh sách tất cả reports đã gửi
- ✅ Trạng thái real-time (pending → investigating → verified/rejected → resolved)
- ✅ Admin notes (nếu có)
- ✅ Màu sắc theo status

#### **Xem chi tiết** (`FraudReportDetailScreen`)
**Path:** `lib/screens/user/fraud_report/fraud_report_detail_screen.dart`

**Hiển thị:**
- ✅ Toàn bộ thông tin báo cáo
- ✅ Ảnh chứng cứ (zoom được)
- ✅ Phản hồi từ Admin
- ✅ Timeline xử lý

---

### **2. ADMIN**

#### **Dashboard** (`AdminFraudReportsTab`)
**Path:** `lib/screens/admin/tabs/admin_fraud_reports_tab.dart`

**Tính năng:**
- ✅ Thống kê tổng quan (6 cards):
  - Tổng báo cáo
  - Chờ xử lý
  - Đang điều tra
  - Đã xác minh
  - Từ chối
  - Đã giải quyết
- ✅ Filter theo status
- ✅ Danh sách real-time
- ✅ Màu sắc theo severity & status

#### **Xử lý báo cáo** (`AdminFraudReportDetailPage`)
**Path:** `lib/screens/admin/pages/admin_fraud_report_detail_page.dart`

**Tính năng:**
- ✅ Xem đầy đủ thông tin:
  - Thông tin người báo cáo
  - Sản phẩm & Brand
  - Vị trí + GPS coordinates
  - Ảnh chứng cứ (zoom full screen)
- ✅ **Hành động:**
  - 🔵 **Bắt đầu điều tra** (pending → investigating)
  - ✅ **Xác minh** (→ verified) → Tự động thông báo Brand
  - ❌ **Từ chối** (→ rejected)
  - ✔️ **Đã giải quyết** (→ resolved)
- ✅ Thêm ghi chú Admin
- ✅ Xóa báo cáo

---

### **3. BRAND**

#### **Dashboard** (`BrandFraudReportsScreen`)
**Path:** `lib/screens/brand/brand_fraud_reports_screen.dart`

**Tính năng:**
- ✅ Thống kê báo cáo liên quan đến sản phẩm brand:
  - Đã xác minh (QUAN TRỌNG!)
  - Đang điều tra
  - Đã giải quyết
- ✅ ⚠️ **Cảnh báo** nếu có báo cáo xác minh
- ✅ Danh sách reports về products của brand
- ✅ Xem chi tiết từng báo cáo

**Mục đích:**
- Brand biết sản phẩm nào bị làm giả
- Ở đâu có hàng giả (location)
- Mức độ nghiêm trọng
- Hình ảnh hàng giả để so sánh

---

## 🔔 HỆ THỐNG THÔNG BÁO

### **Tự động gửi notification:**

1. **Khi User tạo report mới:**
   - → Tất cả Admins nhận thông báo

2. **Khi Admin xác minh report:**
   - → Brand nhận thông báo (nếu có brandId)
   - → User nhận thông báo

3. **Khi Admin cập nhật status:**
   - → User nhận thông báo về tiến độ

---

## 🗂️ FIRESTORE STRUCTURE

### Collection: `fraudReports`

```json
{
  "reporterId": "user123",
  "reporterName": "Nguyễn Văn A",
  "reporterEmail": "user@email.com",
  "productId": "prod456",
  "productName": "iPhone 15 Pro Max",
  "brandId": "brand789",
  "brandName": "Apple Official",
  "title": "Phát hiện iPhone giả tại cửa hàng XYZ",
  "description": "Máy có logo lệch, pin kém...",
  "imageUrls": ["url1", "url2", "url3"],
  "location": "123 Đường ABC, Quận 1, TP.HCM",
  "latitude": 10.7769,
  "longitude": 106.7009,
  "storeName": "Cửa hàng XYZ",
  "status": "verified",
  "adminId": "admin001",
  "adminName": "Admin Tèo",
  "adminNotes": "Đã xác minh qua hình ảnh. Đây là hàng nhái chất lượng kém",
  "reviewedAt": "2025-12-06T10:00:00Z",
  "severity": "high",
  "notifiedBrand": true,
  "createdAt": "2025-12-05T14:30:00Z",
  "updatedAt": "2025-12-06T10:00:00Z"
}
```

---

## 📊 WORKFLOW

### **1. User Report Flow**
```
User phát hiện hàng giả
    ↓
Chụp ảnh, mô tả
    ↓
Tạo báo cáo (status: pending)
    ↓
Admin nhận notification
```

### **2. Admin Processing Flow**
```
Admin xem báo cáo mới
    ↓
Bắt đầu điều tra (status: investigating)
    ↓
Kiểm tra ảnh, thông tin
    ↓
├─→ Xác minh (verified) → Thông báo Brand
├─→ Từ chối (rejected) → Thông báo User lý do
└─→ Giải quyết (resolved) → Đóng case
```

### **3. Brand Monitoring Flow**
```
Brand nhận notification
    ↓
Xem báo cáo chi tiết
    ↓
Biết được:
  - Sản phẩm nào bị làm giả
  - Ở đâu
  - Hình ảnh hàng giả
    ↓
Có biện pháp xử lý (kiện, cảnh báo...)
```

---

## 🎨 MÀU SẮC STATUS

- 🟠 **Pending**: Chờ xử lý (Orange)
- 🔵 **Investigating**: Đang điều tra (Blue)
- 🟢 **Verified**: Đã xác minh (Green)
- 🔴 **Rejected**: Từ chối (Red)
- 🟢 **Resolved**: Đã giải quyết (Teal)

## 🎯 SEVERITY LEVELS

- 🟢 **Low**: Nghi ngờ nhẹ
- 🟡 **Medium**: Khả năng cao là giả
- 🟠 **High**: Chắc chắn là giả, ảnh hưởng lớn
- 🔴 **Critical**: Giả nghiêm trọng, nguy hiểm người dùng

---

## 🔗 INTEGRATION POINTS

### **Tích hợp vào UI hiện có:**

1. **Màn hình scan result:**
   - Thêm button "Báo cáo hàng giả" khi phát hiện sản phẩm nghi ngờ
   - Tự động đổ productId, brandId vào form

2. **Home screen:**
   - Tab/button "Báo cáo của tôi"
   - Badge hiển thị số report đang pending

3. **Brand dashboard:**
   - Widget cảnh báo nếu có report verified
   - Link nhanh đến BrandFraudReportsScreen

4. **Admin menu:**
   - ✅ Đã thêm tab "Báo cáo Hàng giả" (index 3)
   - ✅ Đã xóa "Quản lý Bài viết" & "Quản lý Tin tức"

---

## 📦 DEPENDENCIES CẦN THÊM

Thêm vào `pubspec.yaml`:

```yaml
dependencies:
  image_picker: ^1.0.0        # Upload ảnh
  geolocator: ^10.0.0         # Lấy GPS
  geocoding: ^2.1.0           # Chuyển GPS → địa chỉ
  firebase_storage: ^11.5.0   # Upload ảnh lên Firebase
```

Chạy:
```bash
flutter pub get
```

---

## ✅ CHECKLIST HOÀN THÀNH

### Core System:
- ✅ FraudReportModel
- ✅ FraudReportService
- ✅ Notification integration

### User Screens:
- ✅ CreateFraudReportScreen
- ✅ UserReportsScreen
- ✅ FraudReportDetailScreen

### Admin Screens:
- ✅ AdminFraudReportsTab
- ✅ AdminFraudReportDetailPage
- ✅ Đã tích hợp vào admin_screen

### Brand Screens:
- ✅ BrandFraudReportsScreen

### TODO (Tùy chọn):
- ⏳ Thêm button "Báo cáo" vào scan result screen
- ⏳ Thêm navigation vào home/brand screens
- ⏳ Setup Firestore security rules cho fraudReports
- ⏳ Thêm export Excel báo cáo cho Admin
- ⏳ Map hiển thị vị trí hàng giả

---

## 🚀 CÁCH SỬ DỤNG

### **1. User muốn báo cáo:**
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => CreateFraudReportScreen(
      productId: 'optional_product_id',
      productName: 'Tên sản phẩm',
      brandId: 'optional_brand_id',
      brandName: 'Tên brand',
    ),
  ),
);
```

### **2. User xem lịch sử:**
```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const UserReportsScreen()),
);
```

### **3. Brand xem reports:**
```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const BrandFraudReportsScreen()),
);
```

---

## 🔒 FIRESTORE SECURITY RULES

Thêm vào `firestore.rules`:

```javascript
// Fraud Reports
match /fraudReports/{reportId} {
  // User có thể tạo report
  allow create: if request.auth != null;
  
  // User chỉ đọc được reports của mình
  allow read: if request.auth != null && (
    request.auth.uid == resource.data.reporterId ||  // User's own reports
    request.auth.uid == resource.data.brandId ||     // Brand's related reports
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'admin'  // Admin sees all
  );
  
  // Chỉ Admin mới update/delete
  allow update, delete: if request.auth != null && 
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'admin';
}
```

---

## 🎯 LỢI ÍCH

### **Cho User:**
- Báo cáo hàng giả dễ dàng
- Góp phần bảo vệ cộng đồng
- Tracking tiến độ xử lý

### **Cho Brand:**
- Biết được sản phẩm nào bị làm giả
- Vị trí phát hiện hàng giả
- Bằng chứng hình ảnh
- Dữ liệu để kiện tụng

### **Cho Admin:**
- Quản lý tập trung
- Xử lý nhanh chóng
- Thống kê hàng giả
- Bảo vệ uy tín hệ thống

---

## 📞 HỖ TRỢ

Nếu có vấn đề, kiểm tra:
1. ✅ Firebase Storage rules (cho upload ảnh)
2. ✅ Firestore indexes (cho queries phức tạp)
3. ✅ Location permissions (iOS/Android)
4. ✅ Camera permissions (cho chụp ảnh)

---

**Hệ thống hoàn chỉnh và sẵn sàng sử dụng! 🚀**
