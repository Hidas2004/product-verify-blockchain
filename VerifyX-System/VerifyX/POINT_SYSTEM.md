# Hệ thống Điểm và Hạng - VerifyX

## Tổng quan
Hệ thống tính điểm và xếp hạng người dùng dựa trên hoạt động xác thực sản phẩm trong ứng dụng VerifyX.

## Cách tính điểm

### 1. Nguồn dữ liệu
Dữ liệu được lấy từ Firebase Firestore collection `verifications`:
```
verifications/
├── {verificationId}/
│   ├── userId: "ID người dùng"
│   ├── productId: "ID sản phẩm"
│   ├── isAuthentic: true/false
│   ├── verifiedAt: Timestamp
│   └── ...
```

### 2. Công thức tính điểm

**Điểm cơ bản:**
- Mỗi lần quét sản phẩm = **10 điểm**

**Điểm thưởng:**
- Sản phẩm xác thực thành công (isAuthentic = true) = **+5 điểm**
- Sản phẩm giả (isAuthentic = false) = chỉ nhận điểm cơ bản

**Ví dụ:**
```dart
// Quét 1 sản phẩm thật
totalPoints = 10 (cơ bản) + 5 (thưởng) = 15 điểm

// Quét 1 sản phẩm giả  
totalPoints = 10 (cơ bản) = 10 điểm

// Quét 10 sản phẩm (7 thật, 3 giả)
totalPoints = (7 × 15) + (3 × 10) = 105 + 30 = 135 điểm
```

### 3. Code implementation

```dart
StreamBuilder<QuerySnapshot>(
  stream: FirebaseFirestore.instance
      .collection('verifications')
      .where('userId', isEqualTo: currentUser?.uid)
      .snapshots(),
  builder: (context, verificationSnapshot) {
    final verifications = verificationSnapshot.data?.docs ?? [];
    final scanCount = verifications.length;
    
    // Tính điểm
    int totalPoints = 0;
    for (var doc in verifications) {
      final data = doc.data() as Map<String, dynamic>;
      totalPoints += 10; // Điểm cơ bản
      if (data['isAuthentic'] == true) {
        totalPoints += 5; // Bonus
      }
    }
    
    // ... hiển thị scanCount và totalPoints
  },
)
```

## Hệ thống Hạng (Ranking)

### Các hạng và điều kiện

| Hạng | Điểm yêu cầu | Màu sắc | Mô tả |
|------|--------------|---------|--------|
| **Bronze** | 0 - 149 | #CD7F32 | Người dùng mới |
| **Silver** | 150 - 299 | #C0C0C0 | Người dùng tích cực |
| **Gold** | 300 - 499 | #FFD700 | Người dùng trung thành |
| **Platinum** | 500+ | #E5E4E2 | Người dùng VIP |

### Logic xếp hạng

```dart
String rank;
Color rankColor;

if (totalPoints >= 500) {
  rank = 'Platinum';
  rankColor = const Color(0xFFE5E4E2);
} else if (totalPoints >= 300) {
  rank = 'Gold';
  rankColor = const Color(0xFFFFD700);
} else if (totalPoints >= 150) {
  rank = 'Silver';
  rankColor = const Color(0xFFC0C0C0);
} else {
  rank = 'Bronze';
  rankColor = const Color(0xFFCD7F32);
}
```

## Hiển thị trên UI

### Menu Page (Profile Header)
Hiển thị 3 thẻ thống kê:

1. **Đã quét**: Tổng số lần quét (verifications.length)
2. **Điểm**: Tổng điểm tích lũy (totalPoints)
3. **Hạng**: Hạng hiện tại với màu sắc tương ứng

```dart
_buildStatCard(
  icon: Icons.verified_user,
  label: 'Đã quét',
  value: scanCount.toString(),
),
_buildStatCard(
  icon: Icons.star,
  label: 'Điểm',
  value: totalPoints.toString(),
),
_buildStatCard(
  icon: Icons.emoji_events,
  label: 'Hạng',
  value: rank,
  valueColor: rankColor, // Màu theo hạng
),
```

## Cách tạo dữ liệu test

### 1. Thêm verification vào Firebase

```javascript
// Firebase Console -> Firestore
// Collection: verifications

// Document 1 - Sản phẩm thật
{
  userId: "b77y7dGp6OM0vUQ1rpzXZYU6w0p1",
  productId: "product123",
  batchId: "batch456",
  isAuthentic: true,
  verifiedAt: Timestamp.now(),
  location: {...}
}

// Document 2 - Sản phẩm giả
{
  userId: "b77y7dGp6OM0vUQ1rpzXZYU6w0p1",
  productId: "product789",
  batchId: "batch012",
  isAuthentic: false,
  verifiedAt: Timestamp.now(),
  location: {...}
}
```

### 2. Test các mức hạng

**Bronze (0-149 điểm):**
- Tạo 10 verifications với isAuthentic = true
- Điểm = 10 × 15 = 150 → Đạt Silver

**Silver (150-299 điểm):**
- Tạo 15 verifications thật
- Điểm = 15 × 15 = 225 điểm

**Gold (300-499 điểm):**
- Tạo 25 verifications thật
- Điểm = 25 × 15 = 375 điểm

**Platinum (500+ điểm):**
- Tạo 40 verifications thật
- Điểm = 40 × 15 = 600 điểm

## Tính năng mở rộng (Future)

### 1. Điểm thưởng đặc biệt
- Quét liên tục nhiều ngày: +10 điểm/ngày
- Mời bạn bè tham gia: +20 điểm/người
- Đánh giá sản phẩm: +5 điểm/đánh giá

### 2. Hệ thống nhiệm vụ
```dart
// Collection: missions
{
  id: "daily_scan",
  title: "Quét 5 sản phẩm hôm nay",
  points: 50,
  requirement: {
    type: "scan_count",
    count: 5,
    period: "daily"
  }
}
```

### 3. Rewards tương ứng với hạng
- Bronze: Không có ưu đãi
- Silver: Giảm 5% phí giao dịch
- Gold: Giảm 10% + Ưu tiên hỗ trợ
- Platinum: Giảm 15% + VIP support + Early access

## Real-time Updates

Dữ liệu được cập nhật real-time nhờ StreamBuilder:
- Khi user quét sản phẩm mới → Tự động cập nhật số lần quét
- Điểm tăng ngay lập tức
- Hạng thay đổi tự động khi đạt milestone

## Lưu ý khi triển khai

1. **Performance**: Cache điểm trong users collection để tránh query quá nhiều
2. **Security Rules**: Chỉ user mới được tạo verification của mình
3. **Validation**: Kiểm tra duplicate verification (cùng productId + userId)
4. **History**: Lưu lịch sử thay đổi hạng trong subcollection

```dart
// Tối ưu: Cache điểm trong user document
users/{userId}/
├── displayName: "..."
├── email: "..."
├── totalPoints: 156  // Cache
├── currentRank: "Gold"  // Cache
└── lastUpdated: Timestamp
```

## Test Cases

```dart
// Test 1: User mới (chưa có verification)
expect(scanCount, 0);
expect(totalPoints, 0);
expect(rank, 'Bronze');

// Test 2: User có 10 verifications (tất cả thật)
expect(scanCount, 10);
expect(totalPoints, 150);
expect(rank, 'Silver');

// Test 3: User có 25 verifications (20 thật, 5 giả)
expect(scanCount, 25);
expect(totalPoints, (20 * 15) + (5 * 10)); // 350
expect(rank, 'Gold');
```
