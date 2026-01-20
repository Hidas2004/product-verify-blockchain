import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/fraud_report_model.dart';
import '../../../services/fraud_report_service.dart';

class FraudReportDetailScreen extends StatelessWidget {
  final String reportId;

  const FraudReportDetailScreen({super.key, required this.reportId});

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
    final reportService = FraudReportService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết báo cáo'),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<FraudReportModel?>(
        future: reportService.getReportById(reportId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Không tìm thấy báo cáo'));
          }

          final report = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getStatusColor(report.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _getStatusColor(report.status),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 48,
                        color: _getStatusColor(report.status),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        report.getStatusText(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(report.status),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                const Text(
                  'Tiêu đề',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  report.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Product info
                if (report.productName != null) ...[
                  _buildInfoCard(
                    icon: Icons.inventory_2,
                    title: 'Sản phẩm',
                    content: report.productName!,
                    subtitle: report.brandName,
                  ),
                  const SizedBox(height: 16),
                ],

                // Description
                _buildInfoCard(
                  icon: Icons.description,
                  title: 'Mô tả',
                  content: report.description,
                ),
                const SizedBox(height: 16),

                // Severity
                _buildInfoCard(
                  icon: Icons.priority_high,
                  title: 'Mức độ nghiêm trọng',
                  content: report.getSeverityText(),
                ),
                const SizedBox(height: 16),

                // Location
                if (report.location != null) ...[
                  _buildInfoCard(
                    icon: Icons.location_on,
                    title: 'Vị trí',
                    content: report.location!,
                    subtitle: report.storeName,
                  ),
                  const SizedBox(height: 16),
                ],

                // Images
                if (report.imageUrls.isNotEmpty) ...[
                  const Text(
                    'Ảnh chứng cứ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: report.imageUrls.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => Dialog(
                                    child: InteractiveViewer(
                                      child: Image.network(report.imageUrls[index]),
                                    ),
                                  ),
                                );
                              },
                              child: Image.network(
                                report.imageUrls[index],
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Date info
                _buildInfoCard(
                  icon: Icons.calendar_today,
                  title: 'Ngày tạo',
                  content: DateFormat('dd/MM/yyyy HH:mm').format(report.createdAt),
                ),
                const SizedBox(height: 16),

                // Admin response
                if (report.adminNotes != null && report.adminNotes!.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.admin_panel_settings, color: Colors.blue[700]),
                            const SizedBox(width: 8),
                            Text(
                              'Phản hồi từ Admin',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          report.adminNotes!,
                          style: const TextStyle(fontSize: 14),
                        ),
                        if (report.reviewedAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Xử lý lúc: ${DateFormat('dd/MM/yyyy HH:mm').format(report.reviewedAt!)}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String content,
    String? subtitle,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.red[700]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content,
                    style: const TextStyle(fontSize: 16),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
