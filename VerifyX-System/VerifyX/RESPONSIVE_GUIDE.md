# Hướng dẫn sử dụng Responsive Text & Layout

## 📱 Tổng quan

VerifyX được thiết kế với responsive design:
- **Mobile (Consumer)**: App truyền thống với bottom navigation
- **Web (Admin & Brand)**: Giao diện desktop với sidebar

## 🎯 Cách sử dụng Responsive Text

### 1. Import

```dart
import 'package:verifyx/core/constants/constants.dart'; // Bao gồm tất cả utilities
```

### 2. Sử dụng Extension (Cách dễ nhất)

```dart
// Trong build method
Text(
  'Tiêu đề chính',
  style: context.h1, // Tự động responsive
);

Text(
  'Tiêu đề phụ',
  style: context.h2.copyWith(color: Colors.blue),
);

Text(
  'Nội dung thông thường',
  style: context.body,
);
```

### 3. Sử dụng Widgets có sẵn

```dart
import 'package:verifyx/widgets/common/responsive_text_widgets.dart';

H1('Tiêu đề lớn'), // Tự động responsive
H2('Tiêu đề vừa', color: Colors.blue),
H3('Tiêu đề nhỏ', fontWeight: FontWeight.w500),
BodyText('Nội dung', maxLines: 2, overflow: TextOverflow.ellipsis),
CaptionText('Chú thích nhỏ'),
```

### 4. Sử dụng ResponsiveText trực tiếp

```dart
Text(
  'Custom text',
  style: ResponsiveText.h1(context, color: Colors.red),
);
```

## 📐 Responsive Layout

### Kiểm tra device type

```dart
if (context.isDesktop) {
  // Hiển thị layout web với sidebar
} else if (context.isTablet) {
  // Layout tablet
} else {
  // Layout mobile
}
```

### Sử dụng Responsive values

```dart
// Padding responsive
Padding(
  padding: EdgeInsets.all(
    Responsive.padding(context, mobile: 16, web: 32),
  ),
  child: ...
);

// Font size responsive
Text(
  'Text',
  style: TextStyle(
    fontSize: Responsive.fontSize(context, mobile: 14, web: 16),
  ),
);

// Spacing responsive
SizedBox(height: Responsive.spacing(context, mobile: 16, web: 24));
```

## 📏 Font Sizes

### Mobile (User app)
- `fontXS`: 12
- `fontSM`: 14
- `fontMD`: 16
- `fontLG`: 18
- `fontXL`: 24
- `font2XL`: 32
- `font3XL`: 42

### Web (Admin & Brand)
- `webFontXS`: 13
- `webFontSM`: 15
- `webFontMD`: 16
- `webFontLG`: 18
- `webFontXL`: 22
- `webFont2XL`: 28
- `webFont3XL`: 36

## 🎨 Ví dụ thực tế

### Màn hình Admin/Brand (Web)

```dart
Widget build(BuildContext context) {
  return Scaffold(
    body: Padding(
      padding: EdgeInsets.all(
        context.isDesktop ? AppSizes.webPaddingLG : AppSizes.paddingMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tiêu đề - tự động lớn hơn trên web
          H1('Dashboard'),
          SizedBox(height: context.isDesktop ? 24 : 16),
          
          // Card với text responsive
          Card(
            child: Padding(
              padding: EdgeInsets.all(
                context.isDesktop ? 24 : 16,
              ),
              child: Column(
                children: [
                  H2('Thống kê hôm nay'),
                  BodyText('Tổng sản phẩm: 1,234'),
                  CaptionText('Cập nhật 5 phút trước'),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
```

### Table/DataTable (Web)

```dart
DataTable(
  headingTextStyle: context.h3.copyWith(
    fontWeight: FontWeight.bold,
  ),
  dataTextStyle: context.body,
  columns: [
    DataColumn(label: Text('Tên sản phẩm', style: context.h3)),
    DataColumn(label: Text('Số lượng', style: context.h3)),
  ],
  rows: products.map((p) => DataRow(
    cells: [
      DataCell(BodyText(p.name)),
      DataCell(BodyText(p.quantity.toString())),
    ],
  )).toList(),
);
```

## ⚠️ Lưu ý

1. **Luôn dùng context.isDesktop** thay vì `kIsWeb` khi check responsive
2. **Padding/Spacing**: Web cần khoảng cách lớn hơn (16→24, 24→32)
3. **Icon size**: Web dùng `webIconMD` thay vì `iconMD`
4. **Max width**: Web content nên giới hạn `maxContentWidth` (1200px)

## 🔧 Breakpoints

- **Mobile**: < 600px
- **Tablet**: 600px - 1200px
- **Desktop**: >= 1200px

## 📚 Tham khảo

- `lib/utils/responsive.dart` - Utility functions
- `lib/core/theme/responsive_text.dart` - Text styles
- `lib/core/constants/app_sizes.dart` - Size constants
- `lib/widgets/common/responsive_text_widgets.dart` - Ready-to-use widgets
