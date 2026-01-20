import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/constants.dart';
import '../../../providers/auth_provider.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// BRAND INFO EDIT PAGE - ✏️ Chỉnh sửa thông tin Brand
/// ═══════════════════════════════════════════════════════════════════════════
class BrandInfoEditPage extends StatefulWidget {
  const BrandInfoEditPage({super.key});

  @override
  State<BrandInfoEditPage> createState() => _BrandInfoEditPageState();
}

class _BrandInfoEditPageState extends State<BrandInfoEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _brandNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadBrandInfo();
  }

  Future<void> _loadBrandInfo() async {
    setState(() => _isLoading = true);
    
    final authProvider = context.read<AuthProvider>();
    final userModel = authProvider.userModel;
    
    if (userModel != null) {
      _brandNameController.text = userModel.brandName ?? '';
      _addressController.text = userModel.brandAddress ?? '';
      _phoneController.text = userModel.phoneNumber ?? '';
      _websiteController.text = userModel.brandWebsite ?? '';
      _descriptionController.text = userModel.brandDescription ?? '';
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _saveBrandInfo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final uid = authProvider.userModel?.uid;

      if (uid == null) throw Exception('User not logged in');

      final brandName = _brandNameController.text.trim();
      
      // Update Firestore - Cập nhật cả brandName và displayName để đồng nhất
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'brandName': brandName,
        'displayName': brandName, // Đồng bộ displayName với brandName
        'brandAddress': _addressController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'brandWebsite': _websiteController.text.trim(),
        'brandDescription': _descriptionController.text.trim(),
      });

      // Update local user model
      await authProvider.refreshUserModel();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Cập nhật thông tin thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _brandNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chỉnh sửa thông tin Brand'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          if (_isSaving)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: TextButton.icon(
                icon: const Icon(Icons.check, color: Colors.white, size: 18),
                label: const Text(
                  'Lưu',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                onPressed: _saveBrandInfo,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.blue[800],
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoCard(),
                    const SizedBox(height: 24),
                    _buildFormFields(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue[700], size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Thông tin này sẽ hiển thị công khai cho người dùng khi họ xem sản phẩm của bạn.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue[900],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          controller: _brandNameController,
          label: 'Tên Brand',
          icon: Icons.business,
          hint: 'VD: Công ty TNHH ABC',
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập tên brand';
            }
            return null;
          },
        ),
        const SizedBox(height: 20),
        _buildTextField(
          controller: _addressController,
          label: 'Địa chỉ',
          icon: Icons.location_on,
          hint: 'VD: 123 Nguyễn Huệ, Q1, TP.HCM',
          maxLines: 2,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập địa chỉ';
            }
            return null;
          },
        ),
        const SizedBox(height: 20),
        _buildTextField(
          controller: _phoneController,
          label: 'Số điện thoại',
          icon: Icons.phone,
          hint: 'VD: 0901234567',
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập số điện thoại';
            }
            if (!RegExp(r'^[0-9]{10,11}$').hasMatch(value.trim())) {
              return 'Số điện thoại không hợp lệ';
            }
            return null;
          },
        ),
        const SizedBox(height: 20),
        _buildTextField(
          controller: _websiteController,
          label: 'Website',
          icon: Icons.language,
          hint: 'VD: https://example.com',
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 20),
        _buildTextField(
          controller: _descriptionController,
          label: 'Mô tả về Brand',
          icon: Icons.description,
          hint: 'Giới thiệu về công ty, sản phẩm, dịch vụ...',
          maxLines: 5,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập mô tả';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[700]),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }
}
