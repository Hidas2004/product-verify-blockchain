import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';

class BrandVerificationDetailPage extends StatefulWidget {
  final String brandId;
  final Map<String, dynamic> brandData;
  final VoidCallback? onStatusChanged;

  const BrandVerificationDetailPage({
    super.key,
    required this.brandId,
    required this.brandData,
    this.onStatusChanged,
  });

  @override
  State<BrandVerificationDetailPage> createState() => _BrandVerificationDetailPageState();
}

class _BrandVerificationDetailPageState extends State<BrandVerificationDetailPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _rejectionReasonController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _rejectionReasonController.dispose();
    super.dispose();
  }

  Future<void> _updateBrandStatus(String newStatus, {String? rejectionReason}) async {
    setState(() => _isProcessing = true);

    try {
      final adminId = FirebaseAuth.instance.currentUser?.uid;
      final updateData = <String, dynamic>{
        'accountStatus': newStatus,
        'verifiedAt': DateTime.now().toIso8601String(),
        'verifiedBy': adminId,
      };

      if (rejectionReason != null && rejectionReason.isNotEmpty) {
        updateData['rejectionReason'] = rejectionReason;
      } else {
        updateData['rejectionReason'] = null;
      }

      await _firestore.collection('users').doc(widget.brandId).update(updateData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_getSuccessMessage(newStatus)),
            backgroundColor: Colors.green,
          ),
        );
        widget.onStatusChanged?.call();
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
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _getSuccessMessage(String status) {
    switch (status) {
      case 'approved':
        return 'Đã phê duyệt doanh nghiệp';
      case 'rejected':
        return 'Đã từ chối doanh nghiệp';
      case 'suspended':
        return 'Đã tạm khóa doanh nghiệp';
      default:
        return 'Đã cập nhật trạng thái';
    }
  }

  void _showApproveDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            const Text('Phê duyệt doanh nghiệp'),
          ],
        ),
        content: Text(
          'Bạn có chắc chắn muốn phê duyệt doanh nghiệp "${widget.brandData['brandName']}"?\n\n'
          'Sau khi phê duyệt, doanh nghiệp sẽ có thể đăng sản phẩm lên hệ thống.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _updateBrandStatus('approved');
            },
            icon: const Icon(Icons.check),
            label: const Text('Phê duyệt'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.cancel, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Text('Từ chối doanh nghiệp'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn có chắc chắn muốn từ chối doanh nghiệp "${widget.brandData['brandName']}"?',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _rejectionReasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Lý do từ chối *',
                hintText: 'Nhập lý do từ chối...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              final reason = _rejectionReasonController.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Vui lòng nhập lý do từ chối'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              _updateBrandStatus('rejected', rejectionReason: reason);
            },
            icon: const Icon(Icons.cancel),
            label: const Text('Từ chối'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showSuspendDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.block, color: Colors.grey[700], size: 28),
            const SizedBox(width: 12),
            const Text('Tạm khóa doanh nghiệp'),
          ],
        ),
        content: Text(
          'Bạn có chắc chắn muốn tạm khóa doanh nghiệp "${widget.brandData['brandName']}"?\n\n'
          'Doanh nghiệp sẽ không thể đăng sản phẩm mới cho đến khi được kích hoạt lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _updateBrandStatus('suspended');
            },
            icon: const Icon(Icons.block),
            label: const Text('Tạm khóa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[700],
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.brandData['accountStatus'] ?? 'pending';
    final brandName = widget.brandData['brandName'] ?? widget.brandData['displayName'] ?? 'N/A';
    final email = widget.brandData['email'] ?? '';
    final phoneNumber = widget.brandData['phoneNumber'] ?? '';
    final taxCode = widget.brandData['taxCode'] ?? '';
    final businessLicense = widget.brandData['businessLicense'] ?? '';
    final address = widget.brandData['brandAddress'] ?? '';
    final website = widget.brandData['brandWebsite'] ?? '';
    final description = widget.brandData['brandDescription'] ?? '';
    final createdAt = widget.brandData['createdAt'] != null
        ? DateTime.parse(widget.brandData['createdAt'])
        : DateTime.now();
    final verifiedAt = widget.brandData['verifiedAt'] != null
        ? DateTime.parse(widget.brandData['verifiedAt'])
        : null;
    final rejectionReason = widget.brandData['rejectionReason'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        backgroundColor: AppColors.adminSurface,
        elevation: 0,
        title: Text(
          'Chi tiết doanh nghiệp',
          style: GoogleFonts.inter(
            color: AppColors.adminTextPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.adminTextPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            _buildStatusBanner(status),
            const SizedBox(height: 24),

            // Basic Info Card
            _buildCard(
              title: 'Thông tin cơ bản',
              icon: Icons.business,
              child: Column(
                children: [
                  _buildInfoRow('Tên doanh nghiệp', brandName, Icons.business),
                  _buildInfoRow('Email', email, Icons.email),
                  if (phoneNumber.isNotEmpty)
                    _buildInfoRow('Số điện thoại', phoneNumber, Icons.phone),
                  if (taxCode.isNotEmpty)
                    _buildInfoRow('Mã số thuế', taxCode, Icons.receipt_long),
                  if (address.isNotEmpty)
                    _buildInfoRow('Địa chỉ', address, Icons.location_on),
                  if (website.isNotEmpty)
                    _buildInfoRow('Website', website, Icons.language),
                  _buildInfoRow(
                    'Ngày đăng ký',
                    DateFormat('dd/MM/yyyy HH:mm').format(createdAt),
                    Icons.calendar_today,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Description Card
            if (description.isNotEmpty) ...[
              _buildCard(
                title: 'Mô tả doanh nghiệp',
                icon: Icons.description,
                child: Text(
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.adminTextSecondary,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Business License Card
            _buildCard(
              title: 'Giấy phép kinh doanh',
              icon: Icons.document_scanner,
              child: businessLicense.isNotEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            businessLicense,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                color: Colors.grey[200],
                                child: const Center(
                                  child: Icon(
                                    Icons.broken_image,
                                    size: 64,
                                    color: Colors.grey,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () {
                            // Open in full screen or new window
                          },
                          icon: const Icon(Icons.zoom_in),
                          label: const Text('Xem toàn màn hình'),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Chưa tải lên giấy phép kinh doanh',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // Verification Info Card
            if (verifiedAt != null) ...[
              _buildCard(
                title: 'Thông tin xét duyệt',
                icon: Icons.verified,
                child: Column(
                  children: [
                    _buildInfoRow(
                      'Thời gian xét duyệt',
                      DateFormat('dd/MM/yyyy HH:mm').format(verifiedAt),
                      Icons.access_time,
                    ),
                    if (rejectionReason.isNotEmpty) ...[
                      const Divider(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info, size: 20, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lý do từ chối',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rejectionReason,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: AppColors.adminTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Action Buttons
            if (_isProcessing)
              const Center(child: CircularProgressIndicator())
            else
              _buildActionButtons(status),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner(String status) {
    Color bgColor;
    Color textColor;
    IconData icon;
    String text;

    switch (status) {
      case 'approved':
        bgColor = Colors.green;
        textColor = Colors.white;
        icon = Icons.check_circle;
        text = 'Doanh nghiệp đã được phê duyệt';
        break;
      case 'rejected':
        bgColor = Colors.red;
        textColor = Colors.white;
        icon = Icons.cancel;
        text = 'Doanh nghiệp đã bị từ chối';
        break;
      case 'suspended':
        bgColor = Colors.grey[700]!;
        textColor = Colors.white;
        icon = Icons.block;
        text = 'Doanh nghiệp đang bị tạm khóa';
        break;
      default:
        bgColor = Colors.orange;
        textColor = Colors.white;
        icon = Icons.pending_actions;
        text = 'Đang chờ xét duyệt';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.kpiBlue, size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.adminIcon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.adminTextSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.adminTextPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(String status) {
    return Row(
      children: [
        if (status == 'pending' || status == 'rejected') ...[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showApproveDialog,
              icon: const Icon(Icons.check_circle),
              label: const Text('Phê duyệt'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        if (status == 'pending') ...[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showRejectDialog,
              icon: const Icon(Icons.cancel),
              label: const Text('Từ chối'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
        if (status == 'approved') ...[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showSuspendDialog,
              icon: const Icon(Icons.block),
              label: const Text('Tạm khóa'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                // View products of this brand
              },
              icon: const Icon(Icons.inventory),
              label: const Text('Xem sản phẩm'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
        if (status == 'suspended') ...[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showApproveDialog,
              icon: const Icon(Icons.lock_open),
              label: const Text('Mở khóa'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
