import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../../services/fraud_report_service.dart';

class CreateFraudReportScreen extends StatefulWidget {
  final String? productId;
  final String? productName;
  final String? brandId;
  final String? brandName;

  const CreateFraudReportScreen({
    super.key,
    this.productId,
    this.productName,
    this.brandId,
    this.brandName,
  });

  @override
  State<CreateFraudReportScreen> createState() => _CreateFraudReportScreenState();
}

class _CreateFraudReportScreenState extends State<CreateFraudReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _storeNameController = TextEditingController();
  
  final FraudReportService _reportService = FraudReportService();
  final ImagePicker _picker = ImagePicker();
  
  final List<File> _selectedImages = [];
  String _severity = 'medium';
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _storeNameController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final pickedFiles = await _picker.pickMultiImage();
      if (pickedFiles.isNotEmpty && pickedFiles.length + _selectedImages.length <= 5) {
        setState(() {
          _selectedImages.addAll(pickedFiles.map((xFile) => File(xFile.path)));
        });
      } else if (pickedFiles.length + _selectedImages.length > 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tối đa 5 ảnh')),
        );
      }
    } catch (e) {
      debugPrint('Error picking images: $e');
    }
  }



  Future<List<String>> _uploadImages() async {
    List<String> urls = [];
    
    for (var image in _selectedImages) {
      try {
        final fileName = 'fraud_reports/${DateTime.now().millisecondsSinceEpoch}_${urls.length}.jpg';
        final ref = FirebaseStorage.instance.ref().child(fileName);
        await ref.putFile(image);
        final url = await ref.getDownloadURL();
        urls.add(url);
      } catch (e) {
        debugPrint('Error uploading image: $e');
      }
    }
    
    return urls;
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng thêm ít nhất 1 ảnh chứng cứ')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Upload images
      final imageUrls = await _uploadImages();

      // Create report
      await _reportService.createReport(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        imageUrls: imageUrls,
        productId: widget.productId,
        productName: widget.productName,
        brandId: widget.brandId,
        brandName: widget.brandName,
        location: null,
        latitude: null,
        longitude: null,
        storeName: _storeNameController.text.trim().isEmpty 
            ? null 
            : _storeNameController.text.trim(),
        severity: _severity,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Báo cáo đã được gửi thành công'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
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
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo hàng giả'),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product info (if provided)
                    if (widget.productName != null) ...[
                      Card(
                        color: Colors.blue[50],
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.inventory_2, color: Colors.blue),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Sản phẩm',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    Text(
                                      widget.productName!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (widget.brandName != null)
                                      Text(
                                        widget.brandName!,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề *',
                        hintText: 'VD: Phát hiện iPhone giả tại...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập tiêu đề';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Mô tả chi tiết *',
                        hintText: 'Mô tả vấn đề, đặc điểm nghi ngờ...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập mô tả';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Severity
                    const Text('Mức độ nghiêm trọng', 
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'low', label: Text('Thấp')),
                        ButtonSegment(value: 'medium', label: Text('TB')),
                        ButtonSegment(value: 'high', label: Text('Cao')),
                        ButtonSegment(value: 'critical', label: Text('Nguy hiểm')),
                      ],
                      selected: {_severity},
                      onSelectionChanged: (Set<String> selected) {
                        setState(() => _severity = selected.first);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Store name (optional)
                    TextFormField(
                      controller: _storeNameController,
                      decoration: const InputDecoration(
                        labelText: 'Tên cửa hàng (tùy chọn)',
                        hintText: 'VD: Cửa hàng XYZ',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Images
                    const Text(
                      'Ảnh chứng cứ * (Tối đa 5 ảnh)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ..._selectedImages.map((image) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                image,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedImages.remove(image);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )),
                        if (_selectedImages.length < 5)
                          GestureDetector(
                            onTap: _pickImages,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey[400]!),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate, size: 32, color: Colors.grey),
                                  SizedBox(height: 4),
                                  Text('Thêm ảnh', style: TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _submitReport,
                        icon: const Icon(Icons.send),
                        label: const Text('Gửi báo cáo'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
