import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/constants.dart';
import '../../../providers/auth_provider.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// REPORTS & ANALYTICS PAGE - 📊 Báo cáo & Thống kê
/// ═══════════════════════════════════════════════════════════════════════════
/// Hiển thị thống kê chi tiết về:
/// - Tổng số sản phẩm, lô hàng, xác thực
/// - Biểu đồ xác thực theo thời gian
/// - Cảnh báo sản phẩm nghi ngờ giả mạo
/// - Top sản phẩm được quét nhiều nhất
/// ═══════════════════════════════════════════════════════════════════════════
class ReportsManagementPage extends StatefulWidget {
  const ReportsManagementPage({super.key});

  @override
  State<ReportsManagementPage> createState() => _ReportsManagementPageState();
}

class _ReportsManagementPageState extends State<ReportsManagementPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final brandId = authProvider.userModel?.uid ?? '';

    if (brandId.isEmpty) {
      return const Center(child: Text('Vui lòng đăng nhập'));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {}); // Trigger rebuild
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildPeriodSelector(),
              const SizedBox(height: 24),
              _buildKPICards(brandId),
              const SizedBox(height: 24),
              _buildVerificationChart(brandId),
              const SizedBox(height: 24),
              _buildSuspiciousProducts(brandId),
              const SizedBox(height: 24),
              _buildTopProducts(brandId),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.analytics, color: Colors.blue[700], size: 28),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Báo cáo & Thống kê',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              'Tổng quan hiệu suất sản phẩm',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
          const Text('Lọc theo khoảng thời gian', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              // Quick filter buttons
              _buildQuickFilterChip('7 ngày', () {
                setState(() {
                  _startDate = DateTime.now().subtract(const Duration(days: 7));
                  _endDate = DateTime.now();
                });
              }),
              const SizedBox(width: 8),
              _buildQuickFilterChip('30 ngày', () {
                setState(() {
                  _startDate = DateTime.now().subtract(const Duration(days: 30));
                  _endDate = DateTime.now();
                });
              }),
              const SizedBox(width: 8),
              _buildQuickFilterChip('Tất cả', () {
                setState(() {
                  _startDate = null;
                  _endDate = null;
                });
              }),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildDateButton(
                  label: 'Từ ngày',
                  date: _startDate,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _startDate ?? DateTime.now().subtract(const Duration(days: 30)),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _startDate = picked);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDateButton(
                  label: 'Đến ngày',
                  date: _endDate,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _endDate ?? DateTime.now(),
                      firstDate: _startDate ?? DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _endDate = picked);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilterChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Text(label, style: TextStyle(color: Colors.blue[700], fontSize: 12)),
      ),
    );
  }

  Widget _buildDateButton({required String label, DateTime? date, required VoidCallback onTap}) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
                  Text(
                    date != null ? dateFormat.format(date) : 'Chọn ngày',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKPICards(String brandId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('products').where('brandId', isEqualTo: brandId).snapshots(),
      builder: (context, productSnapshot) {
        final productCount = productSnapshot.hasData ? productSnapshot.data!.docs.length : 0;

        return StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('batches').where('brandId', isEqualTo: brandId).snapshots(),
          builder: (context, batchSnapshot) {
            final batchCount = batchSnapshot.hasData ? batchSnapshot.data!.docs.length : 0;

            return StreamBuilder<QuerySnapshot>(
              stream: _getVerificationsStream(brandId),
              builder: (context, verifySnapshot) {
                if (verifySnapshot.hasError) {
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.5,
                    children: [
                      _buildKPICard('Sản phẩm', productCount.toString(), Icons.inventory_2, Colors.blue),
                      _buildKPICard('Lô hàng', batchCount.toString(), Icons.local_shipping, Colors.green),
                      _buildKPICard('Lượt quét', '-', Icons.qr_code_scanner, Colors.orange),
                      _buildKPICard('Người dùng', '-', Icons.people, Colors.purple),
                    ],
                  );
                }

                final verifyDocs = verifySnapshot.data?.docs ?? [];
                final verifyCount = verifyDocs.length;
                
                // Đếm unique users
                final uniqueUsers = verifyDocs.map((doc) => doc['userId'] as String).toSet().length;

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.5,
                  children: [
                    _buildKPICard('Sản phẩm', productCount.toString(), Icons.inventory_2, Colors.blue),
                    _buildKPICard('Lô hàng', batchCount.toString(), Icons.local_shipping, Colors.green),
                    _buildKPICard('Lượt quét', verifyCount.toString(), Icons.qr_code_scanner, Colors.orange),
                    _buildKPICard('Người dùng', uniqueUsers.toString(), Icons.people, Colors.purple),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getVerificationsStream(String brandId) {
    // Sử dụng composite index: brandId + verifiedAt
    var query = _firestore
        .collection('verifications')
        .where('brandId', isEqualTo: brandId)
        .orderBy('verifiedAt', descending: true);
    
    // Thêm filter theo date range nếu có
    if (_startDate != null) {
      query = query.where('verifiedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(_startDate!));
    }
    if (_endDate != null) {
      final endOfDay = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
      query = query.where('verifiedAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }
    
    return query.snapshots().handleError((error) {
      print('⚠️ Firestore Error: $error');
      // Nếu lỗi về index, trả về error message rõ ràng
      if (error.toString().contains('index')) {
        throw 'Cần tạo Firestore Index. Xem Console (F12) để click link tạo index.';
      }
      throw error;
    });
  }

  Widget _buildKPICard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.grey[900],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationChart(String brandId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lượt xác thực theo ngày',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: _getVerificationsStream(brandId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SizedBox(
                  height: 200,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 48, color: Colors.orange[700]),
                        const SizedBox(height: 12),
                        Text(
                          'Không thể tải dữ liệu',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.error.toString(),
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final docs = snapshot.data!.docs;
              final chartData = _processChartData(docs);

              if (chartData.isEmpty) {
                return SizedBox(
                  height: 200,
                  child: Center(
                    child: Text(
                      'Chưa có dữ liệu xác thực',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                );
              }

              return SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(show: true, drawVerticalLine: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() >= 0 && value.toInt() < chartData.length) {
                              return Text(
                                chartData[value.toInt()].label,
                                style: const TextStyle(fontSize: 10),
                              );
                            }
                            return const Text('');
                          },
                        ),
                      ),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: chartData
                            .asMap()
                            .entries
                            .map((e) => FlSpot(e.key.toDouble(), e.value.count.toDouble()))
                            .toList(),
                        isCurved: true,
                        color: Colors.blue.shade700,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: Colors.blue.shade100.withOpacity(0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  List<_ChartData> _processChartData(List<QueryDocumentSnapshot> docs) {
    final Map<String, int> dateCounts = {};
    
    // Xác định range từ _startDate và _endDate
    DateTime start = _startDate ?? DateTime.now().subtract(const Duration(days: 30));
    DateTime end = _endDate ?? DateTime.now();
    
    // Nếu range quá lớn (>90 ngày), group theo tuần thay vì ngày
    final daysDiff = end.difference(start).inDays;
    final shouldGroupByWeek = daysDiff > 90;
    
    if (shouldGroupByWeek) {
      // Group theo tuần
      for (var i = 0; i <= daysDiff; i += 7) {
        final date = start.add(Duration(days: i));
        final key = 'T${DateFormat('w').format(date)}';
        dateCounts[key] = 0;
      }
      
      for (var doc in docs) {
        final timestamp = (doc['verifiedAt'] as Timestamp).toDate();
        final key = 'T${DateFormat('w').format(timestamp)}';
        if (dateCounts.containsKey(key)) {
          dateCounts[key] = dateCounts[key]! + 1;
        }
      }
    } else {
      // Group theo ngày
      for (var i = 0; i <= daysDiff; i++) {
        final date = start.add(Duration(days: i));
        final key = DateFormat('dd/MM').format(date);
        dateCounts[key] = 0;
      }
      
      for (var doc in docs) {
        final timestamp = (doc['verifiedAt'] as Timestamp).toDate();
        final key = DateFormat('dd/MM').format(timestamp);
        if (dateCounts.containsKey(key)) {
          dateCounts[key] = dateCounts[key]! + 1;
        }
      }
    }

    return dateCounts.entries.map((e) => _ChartData(e.key, e.value)).toList();
  }

  Widget _buildSuspiciousProducts(String brandId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Icon(Icons.warning_amber, color: Colors.orange[700], size: 24),
              const SizedBox(width: 12),
              const Text(
                'Cảnh báo sản phẩm nghi ngờ',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _getVerificationsStream(brandId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final suspiciousProducts = <String, int>{};
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                if (data['hasSuspiciousActivity'] == true) {
                  final productId = data['productId'] as String;
                  suspiciousProducts[productId] = (suspiciousProducts[productId] ?? 0) + 1;
                }
              }

              if (suspiciousProducts.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green[400], size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'Không phát hiện hoạt động nghi ngờ',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: suspiciousProducts.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final entry = suspiciousProducts.entries.elementAt(index);
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.red[50],
                      child: Icon(Icons.error_outline, color: Colors.red[700]),
                    ),
                    title: Text('Sản phẩm ID: ${entry.key.substring(0, 8)}...'),
                    subtitle: Text('${entry.value} cảnh báo'),
                    trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTopProducts(String brandId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top sản phẩm được quét',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _getVerificationsStream(brandId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final productCounts = <String, int>{};
              for (var doc in snapshot.data!.docs) {
                final productId = doc['productId'] as String;
                productCounts[productId] = (productCounts[productId] ?? 0) + 1;
              }

              final sortedProducts = productCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));

              if (sortedProducts.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Chưa có dữ liệu',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedProducts.length > 5 ? 5 : sortedProducts.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final entry = sortedProducts[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue[50],
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text('Sản phẩm ${entry.key.substring(0, 8)}...'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${entry.value} lượt',
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

}

// Helper class for chart data
class _ChartData {
  final String label;
  final int count;

  _ChartData(this.label, this.count);
}
