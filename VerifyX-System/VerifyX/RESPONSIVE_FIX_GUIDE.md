# Hướng Dẫn Responsive Design - VerifyX

## 📱 Tổng Quan

Hệ thống đã được tối ưu hóa để responsive trên tất cả các kích thước màn hình từ điện thoại nhỏ (< 360px) đến tablet và desktop.

## 🔧 Công Cụ Sẵn Có

### 1. ResponsiveHelper Utility
File: `lib/utils/responsive_helper.dart`

#### Breakpoints:
- **Small Screen**: < 360px (điện thoại nhỏ)
- **Medium Screen**: 360px - 600px (điện thoại thông thường)
- **Large Screen**: >= 600px (tablet)
- **Desktop**: >= 900px

#### Cách Sử Dụng:

```dart
import 'package:verifyx/utils/responsive_helper.dart';

// Kiểm tra kích thước màn hình
if (ResponsiveHelper.isSmallScreen(context)) {
  // Logic cho màn hình nhỏ
}

// Hoặc sử dụng extension
if (context.isSmallScreen) {
  // Logic cho màn hình nhỏ
}
```

### 2. Responsive Font Size

```dart
// Cách 1: Sử dụng ResponsiveHelper
final fontSize = ResponsiveHelper.fontSize(
  context,
  small: 14,   // < 360px
  medium: 16,  // >= 360px
  large: 18,   // >= 600px (optional)
);

// Cách 2: Sử dụng extension
final fontSize = context.responsiveFontSize(
  small: 14,
  medium: 16,
  large: 18,
);

// Cách 3: Sử dụng built-in styles
Text(
  'Hello',
  style: ResponsiveHelper.titleStyle(context),
)
```

### 3. Responsive Padding & Spacing

```dart
// Padding
EdgeInsets.all(
  ResponsiveHelper.padding(context, small: 12, medium: 16, large: 20)
)

// Spacing
SizedBox(width: ResponsiveHelper.spacing(context, small: 8, medium: 12))

// Built-in padding
Container(
  padding: context.responsiveScreenPadding,  // Auto padding
)
```

### 4. Responsive Icon Size

```dart
Icon(
  Icons.home,
  size: context.responsiveIconSize,  // Auto: 20, 24, 28
)

// Hoặc custom
Icon(
  Icons.home,
  size: ResponsiveHelper.iconSize(context, small: 18, medium: 22, large: 26),
)
```

## ✅ Các Màn Hình Đã Fix

### 1. Chat Screens
**Files:**
- `lib/screens/admin/chat/admin_chat_detail_screen.dart`
- `lib/screens/home/pages/messages_page.dart`

**Thay đổi:**
- ✅ Input row có constraints động
- ✅ Icon size điều chỉnh theo màn hình
- ✅ Font size responsive
- ✅ Padding/spacing adaptive
- ✅ Message bubble width adaptive (75% → 80% trên màn hình nhỏ)

```dart
// Trước
padding: const EdgeInsets.all(16),

// Sau
padding: EdgeInsets.all(
  MediaQuery.of(context).size.width < 360 ? 12 : 16,
),
```

### 2. Menu Page
**File:** `lib/screens/home/pages/menu_page.dart`

**Thay đổi:**
- ✅ Profile header text có maxLines và overflow handling
- ✅ Font size điều chỉnh theo màn hình nhỏ
- ✅ Spacing adaptive

```dart
// Profile header
Text(
  displayName,
  style: TextStyle(
    fontSize: MediaQuery.of(context).size.width < 360 ? 15 : 17,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  ),
  overflow: TextOverflow.ellipsis,
  maxLines: 1,
),
```

### 3. Scan Page
**File:** `lib/screens/home/pages/scan_page.dart`

**Thay đổi:**
- ✅ Header padding responsive
- ✅ Scan frame size adaptive (300px → 260px trên màn hình nhỏ)
- ✅ Font size và icon size điều chỉnh
- ✅ Spacing responsive

```dart
// Scan frame
final scanSize = MediaQuery.of(context).size.width < 360 ? 260.0 : 300.0;
Container(
  width: scanSize,
  height: scanSize,
  // ...
)
```

## 🎨 Best Practices

### 1. Luôn Kiểm Tra Màn Hình Nhỏ

```dart
// ❌ Tránh fixed sizes
padding: const EdgeInsets.all(20),
fontSize: 18,

// ✅ Nên dùng responsive
padding: EdgeInsets.all(context.isSmallScreen ? 12 : 20),
fontSize: context.responsiveFontSize(small: 14, medium: 18),
```

### 2. Sử Dụng Flexible/Expanded Trong Row

```dart
// ❌ Dễ bị overflow
Row(
  children: [
    Icon(Icons.home),
    Text('Very long text that might overflow'),
    Icon(Icons.arrow_forward),
  ],
)

// ✅ An toàn
Row(
  children: [
    Icon(Icons.home),
    Expanded(
      child: Text(
        'Very long text that might overflow',
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    ),
    Icon(Icons.arrow_forward),
  ],
)
```

### 3. Thêm maxLines và overflow Cho Text

```dart
Text(
  'Long text',
  overflow: TextOverflow.ellipsis,
  maxLines: 1,
)
```

### 4. Sử Dụng ConstrainedBox Cho Dialogs

```dart
AlertDialog(
  content: ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.of(context).size.width * 0.9,
      maxHeight: MediaQuery.of(context).size.height * 0.7,
    ),
    child: SingleChildScrollView(
      child: // Content
    ),
  ),
)
```

### 5. Chat Bubble Pattern

```dart
Container(
  constraints: BoxConstraints(
    maxWidth: ResponsiveHelper.chatBubbleMaxWidth(context),
  ),
  padding: EdgeInsets.symmetric(
    horizontal: context.isSmallScreen ? 10 : 14,
    vertical: context.isSmallScreen ? 8 : 10,
  ),
  child: Text(message),
)
```

## 📐 Breakpoint Reference

| Kích Thước | Width | Thiết Bị | Padding | Font Size (Body) | Icon Size |
|------------|-------|----------|---------|------------------|-----------|
| Small | < 360px | iPhone SE, Small Android | 12px | 14px | 20px |
| Medium | 360-600px | iPhone, Android thông thường | 16px | 15px | 24px |
| Large | 600-900px | Tablet nhỏ | 20px | 16px | 28px |
| Desktop | >= 900px | Tablet lớn, Desktop | 24px | 18px | 32px |

## 🔍 Testing Checklist

Khi test responsive, kiểm tra:

- [ ] Text không bị overflow (có ellipsis)
- [ ] Row/Column có Expanded/Flexible khi cần
- [ ] Padding/spacing phù hợp với màn hình
- [ ] Icon size rõ ràng trên màn hình nhỏ
- [ ] Button không bị quá nhỏ để tap
- [ ] Dialog/BottomSheet có SingleChildScrollView
- [ ] Image có constraints để không bị quá lớn
- [ ] Input field có đủ chỗ cho bàn phím

## 🚀 Quick Fixes Cho Overflow

### Fix 1: Text Overflow
```dart
// Add these
overflow: TextOverflow.ellipsis,
maxLines: 1,
```

### Fix 2: Row Overflow
```dart
// Wrap text trong Expanded
Expanded(child: Text('...'))
```

### Fix 3: Column Overflow
```dart
// Wrap trong SingleChildScrollView
SingleChildScrollView(
  child: Column(children: [...])
)
```

### Fix 4: Image Overflow
```dart
// Add constraints
Image.network(
  url,
  width: MediaQuery.of(context).size.width * 0.8,
  fit: BoxFit.contain,
)
```

## 📱 Thiết Bị Test

**Recommended:**
- iPhone SE (375x667) - Small screen
- iPhone 12 (390x844) - Medium screen  
- iPad Mini (768x1024) - Tablet
- Desktop (1920x1080) - Large screen

**Trong Flutter DevTools:**
```
flutter run -d chrome --web-browser-flag="--window-size=360,640"
```

## 🎯 Migration Guide

Nếu có màn hình mới bị overflow:

1. Import responsive_helper:
```dart
import 'package:verifyx/utils/responsive_helper.dart';
```

2. Thay fixed padding:
```dart
// Trước
padding: const EdgeInsets.all(16),

// Sau
padding: context.responsiveScreenPadding,
```

3. Thay fixed font size:
```dart
// Trước
fontSize: 16,

// Sau
fontSize: context.responsiveFontSize(small: 14, medium: 16),
```

4. Add Expanded cho Text trong Row:
```dart
Expanded(
  child: Text('...', overflow: TextOverflow.ellipsis),
)
```

5. Test trên màn hình nhỏ (360px width)

## 💡 Tips

1. **MediaQuery.of(context).size.width < 360** - Check cho màn hình nhỏ
2. **context.isSmallScreen** - Extension tiện lợi
3. **Expanded** - Giải pháp cho hầu hết overflow trong Row
4. **SingleChildScrollView** - Giải pháp cho overflow trong Column
5. **ConstrainedBox** - Giới hạn kích thước widget
6. **FittedBox** - Scale widget để fit trong không gian

---

**Cập nhật:** 6/12/2025  
**Tác giả:** GitHub Copilot  
**Version:** 1.0
