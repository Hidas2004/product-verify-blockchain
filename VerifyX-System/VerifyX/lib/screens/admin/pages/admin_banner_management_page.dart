import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../models/banner_model.dart';
import '../../../services/banner_service.dart';
import '../../../core/constants/app_colors.dart';

class AdminBannerManagementPage extends StatefulWidget {
  const AdminBannerManagementPage({super.key});

  @override
  State<AdminBannerManagementPage> createState() => _AdminBannerManagementPageState();
}

class _AdminBannerManagementPageState extends State<AdminBannerManagementPage> {
  final BannerService _bannerService = BannerService();
  final ImagePicker _picker = ImagePicker();

  // Upload ảnh lên Cloudinary
  Future<String?> _uploadImageToCloudinary(dynamic imageFile) async {
    try {
      const String cloudName = "dopm7cxdp"; 
      const String uploadPreset = "verifyx_preset";

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
        ),
      );
      FormData formData;

      if (kIsWeb) {
        // Web: imageFile là Uint8List
        formData = FormData.fromMap({
          "upload_preset": uploadPreset,
          "file": MultipartFile.fromBytes(imageFile, filename: "banner_upload.jpg"),
          "folder": "banners",
          "quality": "auto:good", // Tự động tối ưu quality
          "fetch_format": "auto", // Tự động chọn format tốt nhất
        });
      } else {
        // Mobile: imageFile là File
        formData = FormData.fromMap({
          "upload_preset": uploadPreset,
          "file": await MultipartFile.fromFile((imageFile as File).path),
          "folder": "banners",
          "quality": "auto:good",
          "fetch_format": "auto",
        });
      }

      debugPrint("🚀 Đang upload banner lên Cloudinary...");
      
      final response = await dio.post(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
        data: formData,
        onSendProgress: (sent, total) {
          final progress = (sent / total * 100).toStringAsFixed(0);
          debugPrint("📤 Upload progress: $progress%");
        },
      );

      if (response.statusCode == 200) {
        final url = response.data['secure_url'];
        debugPrint("✅ Upload banner thành công: $url");
        return url;
      } else {
        debugPrint("❌ Upload thất bại: ${response.statusMessage}");
        return null;
      }
    } catch (e) {
      debugPrint('❌ Lỗi upload Cloudinary: $e');
      return null;
    }
  }

  void _showBannerDialog({BannerModel? banner}) {
    final isEdit = banner != null;
    final titleController = TextEditingController(text: banner?.title ?? '');
    final subtitleController = TextEditingController(text: banner?.subtitle ?? '');
    dynamic selectedImage; // Có thể là File hoặc Uint8List
    String? existingImageUrl = banner?.imageUrl;
    bool isActive = banner?.isActive ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Chỉnh sửa Banner' : 'Thêm Banner mới'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: subtitleController,
                  decoration: const InputDecoration(
                    labelText: 'Phụ đề',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Image picker
                Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: kIsWeb
                              ? Image.memory(selectedImage, fit: BoxFit.cover) // Web: Uint8List
                              : Image.file(selectedImage as File, fit: BoxFit.cover), // Mobile: File
                        )
                      : existingImageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(existingImageUrl, fit: BoxFit.cover),
                            )
                          : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.image, size: 40, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text('Chưa chọn ảnh', style: TextStyle(color: Colors.grey[600])),
                                ],
                              ),
                            ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () async {
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1920, // Giới hạn chiều rộng để giảm kích thước
                      imageQuality: 85, // Nén ảnh 85% quality
                    );
                    if (image != null) {
                      if (kIsWeb) {
                        // Web: Đọc bytes
                        final bytes = await image.readAsBytes();
                        setDialogState(() {
                          selectedImage = bytes;
                        });
                      } else {
                        // Mobile: Sử dụng File
                        setDialogState(() {
                          selectedImage = File(image.path);
                        });
                      }
                    }
                  },
                  icon: const Icon(Icons.upload),
                  label: const Text('Chọn ảnh từ thư viện'),
                ),
                
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Hiển thị'),
                  value: isActive,
                  onChanged: (value) {
                    setDialogState(() {
                      isActive = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.isEmpty || subtitleController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vui lòng điền đầy đủ thông tin')),
                  );
                  return;
                }

                if (!isEdit && selectedImage == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vui lòng chọn ảnh')),
                  );
                  return;
                }

                Navigator.pop(context);
                _showLoadingDialog();

                try {
                  String imageUrl = existingImageUrl ?? '';
                  
                  // Upload new image to Cloudinary if selected
                  if (selectedImage != null) {
                    final uploadedUrl = await _uploadImageToCloudinary(selectedImage);
                    if (uploadedUrl == null) {
                      if (mounted) {
                        Navigator.pop(context); // Close loading
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Lỗi upload ảnh lên Cloudinary'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }
                    imageUrl = uploadedUrl;
                  }

                  final newBanner = BannerModel(
                    id: banner?.id ?? '',
                    title: titleController.text,
                    subtitle: subtitleController.text,
                    imageUrl: imageUrl,
                    order: banner?.order ?? 0,
                    isActive: isActive,
                    createdAt: banner?.createdAt ?? DateTime.now(),
                  );

                  if (isEdit) {
                    await _bannerService.updateBanner(banner.id, newBanner);
                  } else {
                    await _bannerService.addBanner(newBanner);
                  }

                  if (mounted) {
                    Navigator.pop(context); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEdit ? 'Đã cập nhật banner' : 'Đã thêm banner'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Lỗi: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: Text(isEdit ? 'Cập nhật' : 'Thêm'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Đang xử lý...'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _deleteBanner(BannerModel banner) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Bạn có chắc muốn xóa banner "${banner.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _bannerService.deleteBanner(banner.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã xóa banner'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Lỗi: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý Banner'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<BannerModel>>(
        stream: _bannerService.getAllBanners(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }

          final banners = snapshot.data ?? [];

          if (banners.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_not_supported, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Chưa có banner nào',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showBannerDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm Banner'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: banners.length,
            onReorder: (oldIndex, newIndex) async {
              if (oldIndex < newIndex) {
                newIndex -= 1;
              }
              final item = banners.removeAt(oldIndex);
              banners.insert(newIndex, item);
              await _bannerService.reorderBanners(banners);
            },
            itemBuilder: (context, index) {
              final banner = banners[index];
              return Card(
                key: ValueKey(banner.id),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      banner.imageUrl,
                      width: 80,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 80,
                        height: 60,
                        color: Colors.grey[300],
                        child: const Icon(Icons.image_not_supported),
                      ),
                    ),
                  ),
                  title: Text(
                    banner.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(banner.subtitle),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: banner.isActive ? Colors.green : Colors.grey,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              banner.isActive ? 'Hiển thị' : 'Ẩn',
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Thứ tự: ${banner.order}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showBannerDialog(banner: banner),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteBanner(banner),
                      ),
                      const Icon(Icons.drag_handle, color: Colors.grey),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBannerDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Thêm Banner'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}
