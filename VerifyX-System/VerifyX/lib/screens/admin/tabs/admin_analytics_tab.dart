import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/constants/app_colors.dart';

class AdminAnalyticsTab extends StatefulWidget {
  const AdminAnalyticsTab({super.key});

  @override
  State<AdminAnalyticsTab> createState() => _AdminAnalyticsTabState();
}

class _AdminAnalyticsTabState extends State<AdminAnalyticsTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedPeriod = '7days'; // 7days, 30days, 90days, all
  bool _isLoading = true;
  
  Map<String, dynamic> _analytics = {
    'totalUsers': 0,
    'newUsers': 0,
    'totalScans': 0,
    'authenticRate': 0.0,
    'totalProducts': 0,
    'totalBrands': 0,
    'topProducts': [],
    'topBrands': [],
    'scansByDay': [],
    'userGrowth': [],
    'authenticVsFake': [],
    'scansByRegion': [],
  };

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    
    try {
      debugPrint('=== Loading Analytics Data ===');
      final now = DateTime.now();
      DateTime startDate;
      
      switch (_selectedPeriod) {
        case '7days':
          startDate = now.subtract(const Duration(days: 7));
          break;
        case '30days':
          startDate = now.subtract(const Duration(days: 30));
          break;
        case '90days':
          startDate = now.subtract(const Duration(days: 90));
          break;
        default:
          startDate = DateTime(2020); // All time
      }

      // Total users
      debugPrint('Fetching total users...');
      final usersSnap = await _firestore.collection('users').get();
      final totalUsers = usersSnap.docs.length;
      debugPrint('Total users: $totalUsers');
      
      // New users in period
      debugPrint('Fetching new users...');
      final newUsersSnap = await _firestore
          .collection('users')
          .where('createdAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();
      final newUsers = newUsersSnap.docs.length;
      debugPrint('New users: $newUsers');

      // Total scans
      debugPrint('Fetching verifications...');
      final scansSnap = await _firestore
          .collection('verifications')
          .where('verifiedAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();
      debugPrint('Total scans: ${scansSnap.docs.length}');

      // Calculate authentic rate
      int authenticCount = 0;
      for (var doc in scansSnap.docs) {
        if (doc.data()['isAuthentic'] == true) authenticCount++;
      }
      final authenticRate = scansSnap.docs.isEmpty 
          ? 0.0 
          : (authenticCount / scansSnap.docs.length * 100);

      // Total products and brands
      debugPrint('Fetching products and brands...');
      final productsSnap = await _firestore.collection('products').get();
      final totalProducts = productsSnap.docs.length;
      final brandsSnap = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'brand')
          .get();
      final totalBrands = brandsSnap.docs.length;
      debugPrint('Products: $totalProducts, Brands: $totalBrands');

      // Top products
      final topProducts = await _getTopProducts(startDate);
      
      // Top brands
      final topBrands = await _getTopBrands(startDate);

      // Scans by day
      final scansByDay = _processScansByDay(scansSnap.docs, startDate);

      // User growth
      final userGrowth = await _getUserGrowth(startDate);
      
      // Authentic vs Fake over time
      final authenticVsFake = _processAuthenticVsFake(scansSnap.docs, startDate);
      
      // Scans by region
      final scansByRegion = _processScansByRegion(scansSnap.docs);

      if (mounted) {
        debugPrint('=== Analytics Data Loaded Successfully ===');
        setState(() {
          _analytics = {
            'totalUsers': totalUsers,
            'newUsers': newUsers,
            'totalScans': scansSnap.docs.length,
            'authenticRate': authenticRate,
            'totalProducts': totalProducts,
            'totalBrands': totalBrands,
            'topProducts': topProducts,
            'topBrands': topBrands,
            'scansByDay': scansByDay,
            'userGrowth': userGrowth,
            'authenticVsFake': authenticVsFake,
            'scansByRegion': scansByRegion,
          };
          _isLoading = false;
        });
        debugPrint('UI updated with analytics data');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error loading analytics: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Future<List<Map<String, dynamic>>> _getTopBrands(DateTime startDate) async {
    try {
      final scans = await _firestore
          .collection('verifications')
          .where('verifiedAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();

      Map<String, int> brandScans = {};
      Map<String, String> brandNames = {};

      for (var doc in scans.docs) {
        final data = doc.data();
        final brandId = data['brandId'];
        if (brandId != null) {
          brandScans[brandId] = (brandScans[brandId] ?? 0) + 1;
          
          if (!brandNames.containsKey(brandId)) {
            try {
              final brandDoc = await _firestore.collection('users').doc(brandId).get();
              if (brandDoc.exists) {
                brandNames[brandId] = brandDoc.data()?['brandName'] ?? 
                                     brandDoc.data()?['displayName'] ?? 
                                     brandDoc.data()?['companyName'] ?? 'Unknown';
              }
            } catch (e) {
              brandNames[brandId] = 'Unknown';
            }
          }
        }
      }

      final sorted = brandScans.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sorted.take(5).map((e) => {
        'brandId': e.key,
        'name': brandNames[e.key] ?? 'Unknown',
        'scans': e.value,
      }).toList();
    } catch (e) {
      debugPrint('Error getting top brands: $e');
      return [];
    }
  }
  
  List<Map<String, dynamic>> _processAuthenticVsFake(List<QueryDocumentSnapshot> docs, DateTime startDate) {
    final days = DateTime.now().difference(startDate).inDays;
    List<Map<String, dynamic>> result = [];

    for (int i = 0; i <= days; i++) {
      final date = startDate.add(Duration(days: i));
      int authenticCount = 0;
      int fakeCount = 0;

      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['verifiedAt'] != null) {
          final scanDate = (data['verifiedAt'] as Timestamp).toDate();
          if (scanDate.year == date.year && 
              scanDate.month == date.month && 
              scanDate.day == date.day) {
            if (data['isAuthentic'] == true) {
              authenticCount++;
            } else {
              fakeCount++;
            }
          }
        }
      }

      result.add({
        'date': date, 
        'authentic': authenticCount,
        'fake': fakeCount,
      });
    }

    return result;
  }
  
  List<Map<String, dynamic>> _processScansByRegion(List<QueryDocumentSnapshot> docs) {
    Map<String, int> regionCounts = {};

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      String region = data['region'] ?? data['location'] ?? 'Không xác định';
      
      // Simplify region names
      if (region.contains('Hà Nội') || region.contains('Hanoi')) {
        region = 'Hà Nội';
      } else if (region.contains('Hồ Chí Minh') || region.contains('Ho Chi Minh') || region.contains('Sài Gòn')) {
        region = 'TP.HCM';
      } else if (region.contains('Đà Nẵng') || region.contains('Da Nang')) {
        region = 'Đà Nẵng';
      } else if (region.contains('Cần Thơ') || region.contains('Can Tho')) {
        region = 'Cần Thơ';
      } else if (region.contains('Hải Phòng') || region.contains('Hai Phong')) {
        region = 'Hải Phòng';
      } else if (region == 'Không xác định') {
        // Keep as is
      } else {
        region = 'Tỉnh khác';
      }
      
      regionCounts[region] = (regionCounts[region] ?? 0) + 1;
    }

    final sorted = regionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.map((e) => {
      'region': e.key,
      'count': e.value,
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _getTopProducts(DateTime startDate) async {
    try {
      final scans = await _firestore
          .collection('verifications')
          .where('verifiedAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();

      Map<String, int> productScans = {};
      Map<String, String> productNames = {};

      for (var doc in scans.docs) {
        final data = doc.data();
        final productId = data['productId'];
        if (productId != null) {
          productScans[productId] = (productScans[productId] ?? 0) + 1;
          productNames[productId] = data['productName'] ?? 'Unknown';
        }
      }

      final sorted = productScans.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sorted.take(5).map((e) => {
        'productId': e.key,
        'name': productNames[e.key] ?? 'Unknown',
        'scans': e.value,
      }).toList();
    } catch (e) {
      debugPrint('Error getting top products: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> _processScansByDay(List<QueryDocumentSnapshot> docs, DateTime startDate) {
    final days = DateTime.now().difference(startDate).inDays;
    List<Map<String, dynamic>> result = [];

    for (int i = 0; i <= days; i++) {
      final date = startDate.add(Duration(days: i));
      int count = 0;

      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['verifiedAt'] != null) {
          final scanDate = (data['verifiedAt'] as Timestamp).toDate();
          if (scanDate.year == date.year && 
              scanDate.month == date.month && 
              scanDate.day == date.day) {
            count++;
          }
        }
      }

      result.add({'date': date, 'count': count});
    }

    return result;
  }

  Future<List<Map<String, dynamic>>> _getUserGrowth(DateTime startDate) async {
    try {
      final users = await _firestore
          .collection('users')
          .where('createdAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();

      final days = DateTime.now().difference(startDate).inDays;
      List<Map<String, dynamic>> result = [];
      int cumulative = 0;

      for (int i = 0; i <= days; i++) {
        final date = startDate.add(Duration(days: i));
        int count = 0;

        for (var doc in users.docs) {
          final data = doc.data();
          if (data['createdAt'] != null) {
            final userDate = (data['createdAt'] as Timestamp).toDate();
            if (userDate.year == date.year && 
                userDate.month == date.month && 
                userDate.day == date.day) {
              count++;
            }
          }
        }

        cumulative += count;
        result.add({'date': date, 'count': cumulative});
      }

      return result;
    } catch (e) {
      debugPrint('Error getting user growth: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Đang tải dữ liệu phân tích...',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.adminTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1100;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period Selector
          Row(
            children: [
              Text(
                'Thời gian phân tích',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.adminTextPrimary,
                ),
              ),
              const SizedBox(width: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: '7days', label: Text('7 ngày')),
                  ButtonSegment(value: '30days', label: Text('30 ngày')),
                  ButtonSegment(value: '90days', label: Text('90 ngày')),
                  ButtonSegment(value: 'all', label: Text('Toàn bộ')),
                ],
                selected: {_selectedPeriod},
                onSelectionChanged: (Set<String> selected) {
                  setState(() => _selectedPeriod = selected.first);
                  _loadAnalytics();
                },
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Chức năng xuất dữ liệu đang được phát triển')),
                  );
                },
                icon: const Icon(Icons.download),
                label: const Text('Xuất báo cáo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.kpiBlue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _buildKPICard(
                    'Tổng người dùng',
                    '${_analytics['totalUsers']}',
                    Icons.people,
                    AppColors.kpiBlue,
                  ),
                  _buildKPICard(
                    'Người dùng mới',
                    '+${_analytics['newUsers']}',
                    Icons.person_add,
                    AppColors.adminSuccess,
                  ),
                  _buildKPICard(
                    'Lượt quét',
                    '${_analytics['totalScans']}',
                    Icons.qr_code_scanner,
                    AppColors.kpiPurple,
                  ),
                  _buildKPICard(
                    'Tỷ lệ chính hãng',
                    '${_analytics['authenticRate'].toStringAsFixed(1)}%',
                    Icons.verified,
                    AppColors.kpiOrange,
                  ),
                  _buildKPICard(
                    'Tổng sản phẩm',
                    '${_analytics['totalProducts']}',
                    Icons.inventory,
                    const Color(0xFF00BCD4),
                  ),
                  _buildKPICard(
                    'Thương hiệu',
                    '${_analytics['totalBrands']}',
                    Icons.business,
                    const Color(0xFF9C27B0),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Charts Row 1
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildScansChart()),
                const SizedBox(width: 24),
                Expanded(child: _buildUserGrowthChart()),
              ],
            )
          else
            Column(
              children: [
                _buildScansChart(),
                const SizedBox(height: 24),
                _buildUserGrowthChart(),
              ],
            ),
          const SizedBox(height: 24),

          // Charts Row 2
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildAuthenticVsFakeChart()),
                const SizedBox(width: 24),
                Expanded(child: _buildRegionChart()),
              ],
            )
          else
            Column(
              children: [
                _buildAuthenticVsFakeChart(),
                const SizedBox(height: 24),
                _buildRegionChart(),
              ],
            ),
          const SizedBox(height: 24),

          // Top sections
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildTopProductsSection()),
                const SizedBox(width: 24),
                Expanded(child: _buildTopBrandsSection()),
              ],
            )
          else
            Column(
              children: [
                _buildTopProductsSection(),
                const SizedBox(height: 24),
                _buildTopBrandsSection(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildKPICard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 240,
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
                value,
                style: GoogleFonts.inter(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.adminTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScansChart() {
    final data = (_analytics['scansByDay'] as List).cast<Map<String, dynamic>>();
    if (data.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: const Text('Không có dữ liệu'),
      );
    }

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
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
          Text(
            'Lượt quét theo ngày',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey[200]!,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < data.length) {
                          final date = data[value.toInt()]['date'] as DateTime;
                          return Text(
                            DateFormat('dd/MM').format(date),
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (e.value['count'] as int).toDouble(),
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.kpiBlue,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.kpiBlue.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserGrowthChart() {
    final data = (_analytics['userGrowth'] as List).cast<Map<String, dynamic>>();
    if (data.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: const Text('Không có dữ liệu'),
      );
    }

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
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
          Text(
            'Tăng trưởng người dùng',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey[200]!,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < data.length) {
                          final date = data[value.toInt()]['date'] as DateTime;
                          return Text(
                            DateFormat('dd/MM').format(date),
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (e.value['count'] as int).toDouble(),
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.adminSuccess,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.adminSuccess.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopProductsSection() {
    final products = (_analytics['topProducts'] as List).cast<Map<String, dynamic>>();
    
    return Container(
      padding: const EdgeInsets.all(24),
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
          Text(
            'Top sản phẩm được quét nhiều nhất',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (products.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Chưa có dữ liệu'),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final product = products[index];
                final rank = index + 1;
                Color rankColor = rank == 1
                    ? Colors.amber
                    : (rank == 2 ? Colors.grey : Colors.brown);

                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: rankColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: rankColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '$rank',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: rankColor,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        product['name'],
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.adminTextPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.kpiBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${product['scans']} lượt',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: AppColors.kpiBlue,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
  
  Widget _buildAuthenticVsFakeChart() {
    final data = (_analytics['authenticVsFake'] as List).cast<Map<String, dynamic>>();
    if (data.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: const Text('Không có dữ liệu'),
      );
    }

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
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
                'Chính hãng vs Giả mạo',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.adminSuccess.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.adminSuccess,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Chính hãng',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.kpiRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.kpiRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Giả mạo',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey[200]!,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < data.length) {
                          final date = data[value.toInt()]['date'] as DateTime;
                          return Text(
                            DateFormat('dd/MM').format(date),
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (e.value['authentic'] as int).toDouble(),
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.adminSuccess,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.adminSuccess.withOpacity(0.1),
                    ),
                  ),
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (e.value['fake'] as int).toDouble(),
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.kpiRed,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.kpiRed.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildRegionChart() {
    final data = (_analytics['scansByRegion'] as List).cast<Map<String, dynamic>>();
    if (data.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: const Text('Không có dữ liệu'),
      );
    }

    final colors = [
      AppColors.kpiBlue,
      AppColors.kpiOrange,
      AppColors.kpiPurple,
      AppColors.adminSuccess,
      const Color(0xFF00BCD4),
      Colors.amber,
    ];

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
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
          Text(
            'Lượt quét theo khu vực',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: PieChart(
                    PieChartData(
                      sections: data.asMap().entries.map((e) {
                        final index = e.key;
                        final item = e.value;
                        final total = data.fold<int>(0, (sum, d) => sum + (d['count'] as int));
                        final percentage = ((item['count'] as int) / total * 100).toStringAsFixed(1);
                        
                        return PieChartSectionData(
                          color: colors[index % colors.length],
                          value: (item['count'] as int).toDouble(),
                          title: '$percentage%',
                          radius: 80,
                          titleStyle: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: data.length > 6 ? 6 : data.length,
                    itemBuilder: (context, index) {
                      final item = data[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: colors[index % colors.length],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item['region'],
                                style: GoogleFonts.inter(fontSize: 12),
                              ),
                            ),
                            Text(
                              '${item['count']}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTopBrandsSection() {
    final brands = (_analytics['topBrands'] as List).cast<Map<String, dynamic>>();
    
    return Container(
      padding: const EdgeInsets.all(24),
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
          Text(
            'Top thương hiệu',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (brands.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Chưa có dữ liệu'),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: brands.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final brand = brands[index];
                final rank = index + 1;
                Color rankColor = rank == 1
                    ? Colors.amber
                    : (rank == 2 ? Colors.grey : Colors.brown);

                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: rankColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: rankColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '$rank',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: rankColor,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            brand['name'],
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.adminTextPrimary,
                            ),
                          ),
                          Text(
                            'Thương hiệu',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.adminTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9C27B0).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${brand['scans']} lượt',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF9C27B0),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
