import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/fraud_report_model.dart';
import '../../../services/fraud_report_service.dart';
import '../pages/admin_fraud_report_detail_page.dart';

class AdminFraudReportsTab extends StatefulWidget {
  const AdminFraudReportsTab({super.key});

  @override
  State<AdminFraudReportsTab> createState() => _AdminFraudReportsTabState();
}

class _AdminFraudReportsTabState extends State<AdminFraudReportsTab> {
  final FraudReportService _reportService = FraudReportService();
  String _selectedFilter = 'pending';
  
  Map<String, int> _statistics = {
    'total': 0,
    'pending': 0,
    'investigating': 0,
    'verified': 0,
    'rejected': 0,
    'resolved': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    final stats = await _reportService.getReportStatistics();
    if (mounted) {
      setState(() => _statistics = stats);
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

  IconData _getSeverityIcon(String severity) {
    switch (severity) {
      case 'critical':
        return Icons.error;
      case 'high':
        return Icons.warning;
      case 'medium':
        return Icons.info;
      case 'low':
        return Icons.check_circle_outline;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.report_problem, size: 32, color: Colors.red[700]),
              const SizedBox(width: 12),
              Text(
                'Báo cáo Hàng giả',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Quản lý và xử lý báo cáo hàng giả từ người dùng',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.adminTextSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Statistics Cards
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _buildStatCard('Tổng báo cáo', _statistics['total']!, 
                  Icons.report, Colors.purple, 'all'),
              _buildStatCard('Chờ xử lý', _statistics['pending']!, 
                  Icons.pending_actions, Colors.orange, 'pending'),
              _buildStatCard('Đang điều tra', _statistics['investigating']!, 
                  Icons.search, Colors.blue, 'investigating'),
              _buildStatCard('Đã xác minh', _statistics['verified']!, 
                  Icons.verified, Colors.green, 'verified'),
              _buildStatCard('Từ chối', _statistics['rejected']!, 
                  Icons.cancel, Colors.red, 'rejected'),
              _buildStatCard('Đã giải quyết', _statistics['resolved']!, 
                  Icons.check_circle, Colors.teal, 'resolved'),
            ],
          ),
          const SizedBox(height: 24),

          // List Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Danh sách báo cáo',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminTextPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _loadStatistics,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Làm mới',
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Filter chips
                Wrap(
                  spacing: 8,
                  children: [
                    _buildFilterChip('Tất cả', 'all'),
                    _buildFilterChip('Chờ xử lý', 'pending'),
                    _buildFilterChip('Đang điều tra', 'investigating'),
                    _buildFilterChip('Đã xác minh', 'verified'),
                    _buildFilterChip('Từ chối', 'rejected'),
                    _buildFilterChip('Đã giải quyết', 'resolved'),
                  ],
                ),
                const Divider(height: 32),

                // Reports List
                StreamBuilder<List<FraudReportModel>>(
                  stream: _reportService.getAllReports(
                    status: _selectedFilter == 'all' ? null : _selectedFilter,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.report_off,
                                size: 64,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Không có báo cáo nào',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  color: AppColors.adminTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final reports = snapshot.data!;

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: reports.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return _buildReportListItem(report);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon, Color color, String filter) {
    final isSelected = _selectedFilter == filter;
    return InkWell(
      onTap: () {
        setState(() => _selectedFilter = filter);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : AppColors.adminSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
                Text(
                  '$count',
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? color : AppColors.adminTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.adminTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = value);
      },
      selectedColor: _getStatusColor(value).withOpacity(0.2),
    );
  }

  Widget _buildReportListItem(FraudReportModel report) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminFraudReportDetailPage(reportId: report.id),
          ),
        ).then((_) => _loadStatistics());
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(
          children: [
            // Severity icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: report.severity == 'critical' || report.severity == 'high'
                    ? Colors.red.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getSeverityIcon(report.severity),
                color: report.severity == 'critical' || report.severity == 'high'
                    ? Colors.red
                    : Colors.orange,
              ),
            ),
            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.title,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (report.productName != null)
                    Text(
                      '📦 ${report.productName}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.adminTextSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        report.reporterName,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('dd/MM/yyyy').format(report.createdAt),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _getStatusColor(report.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _getStatusColor(report.status),
                ),
              ),
              child: Text(
                report.getStatusText(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(report.status),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
