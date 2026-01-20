import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/fraud_report_model.dart';
import '../../../services/fraud_report_service.dart';

class AdminFraudReportDetailPage extends StatefulWidget {
  final String reportId;

  const AdminFraudReportDetailPage({super.key, required this.reportId});

  @override
  State<AdminFraudReportDetailPage> createState() => _AdminFraudReportDetailPageState();
}

class _AdminFraudReportDetailPageState extends State<AdminFraudReportDetailPage> {
  final FraudReportService _reportService = FraudReportService();
  final TextEditingController _notesController = TextEditingController();
  
  bool _isLoading = false;
  FraudReportModel? _report;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    final report = await _reportService.getReportById(widget.reportId);
    if (mounted && report != null) {
      setState(() {
        _report = report;
        _notesController.text = report.adminNotes ?? '';
      });
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    if (_report == null) return;

    // Show confirmation dialog
    final String title;
    final String message;
    switch (newStatus) {
      case 'investigating':
        title = 'Bắt đầu điều tra?';
        message = 'Báo cáo sẽ chuyển sang trạng thái đang điều tra';
        break;
      case 'verified':
        title = 'Xác minh báo cáo?';
        message = 'Xác nhận đây là báo cáo chính xác. Brand sẽ nhận được thông báo.';
        break;
      case 'rejected':
        title = 'Từ chối báo cáo?';
        message = 'Báo cáo này sẽ bị từ chối vì không đủ bằng chứng hoặc không chính xác';
        break;
      case 'resolved':
        title = 'Đánh dấu đã giải quyết?';
        message = 'Vấn đề đã được xử lý xong';
        break;
      default:
        return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus == 'rejected' ? Colors.red : AppColors.kpiBlue,
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _reportService.updateReportStatus(
        reportId: widget.reportId,
        status: newStatus,
        adminNotes: _notesController.text.trim().isEmpty 
            ? null 
            : _notesController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã cập nhật trạng thái'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadReport();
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

  Future<void> _saveNotes() async {
    setState(() => _isLoading = true);

    try {
      await _reportService.addAdminNote(
        widget.reportId,
        _notesController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã lưu ghi chú'),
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
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteReport() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa báo cáo?'),
        content: const Text('Hành động này không thể hoàn tác'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _reportService.deleteReport(widget.reportId);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã xóa báo cáo'),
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
        setState(() => _isLoading = false);
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'investigating':
        return Colors.blue;
      case 'verified':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'resolved':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_report == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết báo cáo')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết báo cáo'),
        backgroundColor: AppColors.adminSurface,
        actions: [
          IconButton(
            onPressed: _deleteReport,
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Xóa báo cáo',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _getStatusColor(_report!.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getStatusColor(_report!.status),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.report_problem,
                          size: 48,
                          color: _getStatusColor(_report!.status),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _report!.getStatusText(),
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(_report!.status),
                          ),
                        ),
                        Text(
                          'Mức độ: ${_report!.getSeverityText()}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.adminTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Report Info
                  _buildSection('Thông tin báo cáo', [
                    _buildInfoRow('ID', _report!.id),
                    _buildInfoRow('Tiêu đề', _report!.title),
                    _buildInfoRow('Mô tả', _report!.description),
                    _buildInfoRow('Ngày tạo', 
                        DateFormat('dd/MM/yyyy HH:mm').format(_report!.createdAt)),
                  ]),
                  const SizedBox(height: 24),

                  // Reporter Info
                  _buildSection('Người báo cáo', [
                    _buildInfoRow('Tên', _report!.reporterName),
                    _buildInfoRow('Email', _report!.reporterEmail),
                    _buildInfoRow('User ID', _report!.reporterId),
                  ]),
                  const SizedBox(height: 24),

                  // Product Info
                  if (_report!.productName != null) ...[
                    _buildSection('Sản phẩm', [
                      _buildInfoRow('Tên sản phẩm', _report!.productName!),
                      if (_report!.brandName != null)
                        _buildInfoRow('Thương hiệu', _report!.brandName!),
                      if (_report!.productId != null)
                        _buildInfoRow('Product ID', _report!.productId!),
                    ]),
                    const SizedBox(height: 24),
                  ],

                  // Location Info
                  if (_report!.location != null) ...[
                    _buildSection('Vị trí', [
                      _buildInfoRow('Địa chỉ', _report!.location!),
                      if (_report!.storeName != null)
                        _buildInfoRow('Cửa hàng', _report!.storeName!),
                      if (_report!.latitude != null && _report!.longitude != null)
                        _buildInfoRow('Tọa độ', 
                            '${_report!.latitude!.toStringAsFixed(6)}, ${_report!.longitude!.toStringAsFixed(6)}'),
                    ]),
                    const SizedBox(height: 24),
                  ],

                  // Images
                  if (_report!.imageUrls.isNotEmpty) ...[
                    Text(
                      'Ảnh chứng cứ',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _report!.imageUrls.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => Dialog(
                                    child: InteractiveViewer(
                                      child: Image.network(_report!.imageUrls[index]),
                                    ),
                                  ),
                                );
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  _report!.imageUrls[index],
                                  width: 200,
                                  height: 200,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Admin Notes
                  Text(
                    'Ghi chú Admin',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.adminTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Thêm ghi chú về báo cáo này...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _saveNotes,
                    icon: const Icon(Icons.save),
                    label: const Text('Lưu ghi chú'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.kpiBlue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Text(
                    'Hành động',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.adminTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (_report!.status == 'pending')
                        ElevatedButton.icon(
                          onPressed: () => _updateStatus('investigating'),
                          icon: const Icon(Icons.search),
                          label: const Text('Bắt đầu điều tra'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      if (_report!.status != 'verified')
                        ElevatedButton.icon(
                          onPressed: () => _updateStatus('verified'),
                          icon: const Icon(Icons.verified),
                          label: const Text('Xác minh'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      if (_report!.status != 'rejected')
                        ElevatedButton.icon(
                          onPressed: () => _updateStatus('rejected'),
                          icon: const Icon(Icons.cancel),
                          label: const Text('Từ chối'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      if (_report!.status == 'verified' || _report!.status == 'investigating')
                        ElevatedButton.icon(
                          onPressed: () => _updateStatus('resolved'),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Đã giải quyết'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.adminTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.adminTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
