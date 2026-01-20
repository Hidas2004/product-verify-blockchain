import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- KPI DATA ---
  int _totalProducts = 0;   
  int _totalBatches = 0;    
  int _totalScans = 0;      
  int _authenticScans = 0;   
  int _fakeScans = 0;        
  
  List<double> _weeklyScanData = List.filled(7, 0.0);
  List<Map<String, dynamic>> _topBrands = [];
  List<Map<String, dynamic>> _suspiciousProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    try {
      final productSnap = await _firestore.collection('products').count().get();
      final batchSnap = await _firestore.collection('batches').count().get();
      final scanSnap = await _firestore.collection('verifications').get();
      final scanDocs = scanSnap.docs;

      int authenticCount = 0;
      int fakeCount = 0;

      for (var doc in scanDocs) {
        final data = doc.data();
        if (data['isAuthentic'] == true) {
          authenticCount++;
        } else {
          fakeCount++;
        }
      }

      _processChartData(scanDocs);
      await _fetchTopBrands();
      await _fetchSuspiciousProducts();

      if (mounted) {
        setState(() {
          _totalProducts = productSnap.count ?? 0;
          _totalBatches = batchSnap.count ?? 0;
          _totalScans = scanDocs.length;
          _authenticScans = authenticCount;
          _fakeScans = fakeCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải Dashboard: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchTopBrands() async {
    try {
      final verifications = await _firestore.collection('verifications').get();
      Map<String, int> brandScans = {};
      Map<String, String> brandNames = {};

      for (var doc in verifications.docs) {
        final data = doc.data();
        final brandId = data['brandId'];
        if (brandId != null) {
          brandScans[brandId] = (brandScans[brandId] ?? 0) + 1;
        }
      }

      // Get brand names
      for (var brandId in brandScans.keys) {
        try {
          final brandDoc = await _firestore.collection('users').doc(brandId).get();
          if (brandDoc.exists) {
            brandNames[brandId] = brandDoc.data()?['brandName'] ?? brandDoc.data()?['displayName'] ?? 'Brand';
          }
        } catch (e) {
          brandNames[brandId] = 'Brand';
        }
      }

      final sortedBrands = brandScans.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _topBrands = sortedBrands.take(5).map((e) => {
        'brandId': e.key,
        'name': brandNames[e.key] ?? 'Brand',
        'scans': e.value,
      }).toList();
    } catch (e) {
      debugPrint('Error fetching top brands: $e');
    }
  }

  Future<void> _fetchSuspiciousProducts() async {
    try {
      final products = await _firestore
          .collection('verifications')
          .where('result', isEqualTo: 'fake')
          .orderBy('verifiedAt', descending: true)
          .limit(5)
          .get();

      _suspiciousProducts = products.docs.map((doc) {
        final data = doc.data();
        return {
          'productName': data['productName'] ?? 'Sản phẩm',
          'serialNumber': data['serialNumber'] ?? 'N/A',
          'verifiedAt': data['verifiedAt'],
          'location': data['location'] ?? 'Unknown',
        };
      }).toList();
    } catch (e) {
      debugPrint('Error fetching suspicious products: $e');
    }
  }

  void _processChartData(List<QueryDocumentSnapshot> docs) {
    List<double> tempWeek = List.filled(7, 0.0);
    DateTime now = DateTime.now();
    
    for (var doc in docs) {
      try {
        final data = doc.data() as Map<String, dynamic>;
        DateTime? date;
        if (data['verifiedAt'] is Timestamp) {
          date = (data['verifiedAt'] as Timestamp).toDate();
        } else if (data['verifiedAt'] is String) {
          date = DateTime.tryParse(data['verifiedAt']);
        }

        if (date != null) {
          int diff = now.difference(date).inDays;
          if (diff >= 0 && diff < 7) {
            tempWeek[6 - diff] += 1;
          }
        }
      } catch (e) {
        // Ignore parsing errors
      }
    }
    _weeklyScanData = tempWeek;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 1100;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. KPI CARDS - Sử dụng Wrap để tự động xuống dòng khi không đủ chỗ
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildKPICard("Số Sản Phẩm", "$_totalProducts", Icons.inventory_2, AppColors.kpiBlue, width),
              _buildKPICard("Số Lô Hàng", "$_totalBatches", Icons.layers, AppColors.kpiOrange, width),
              _buildKPICard("Tổng Lượt Quét", "$_totalScans", Icons.qr_code_scanner, AppColors.kpiPurple, width),
              _buildKPICard("Quét Chính Hãng", "$_authenticScans", Icons.check_circle, AppColors.adminSuccess, width),
              _buildKPICard("Cảnh Báo Giả", "$_fakeScans", Icons.warning_amber_rounded, AppColors.kpiRed, width),
            ],
          ),

          const SizedBox(height: 24),

          // 2. CHART & LOGS
          isDesktop 
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: _buildChartSection()),
                  const SizedBox(width: 24),
                  Expanded(flex: 4, child: _buildBlockchainFeed()),
                ],
              )
            : Column(
                children: [
                  _buildChartSection(),
                  const SizedBox(height: 24),
                  _buildBlockchainFeed(),
                ],
              ),

          const SizedBox(height: 24),

          // 3. TOP BRANDS & SUSPICIOUS PRODUCTS
          isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildTopBrandsSection()),
                  const SizedBox(width: 24),
                  Expanded(child: _buildSuspiciousProductsSection()),
                ],
              )
            : Column(
                children: [
                  _buildTopBrandsSection(),
                  const SizedBox(height: 24),
                  _buildSuspiciousProductsSection(),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildKPICard(String title, String value, IconData icon, Color color, double screenWidth) {
    // Tính toán width động dựa trên kích thước màn hình
    double cardWidth;
    if (screenWidth >= 1100) {
      cardWidth = (screenWidth - 250 - 48 - 48) / 5; // 5 cards trên 1 hàng (trừ sidebar, padding)
    } else if (screenWidth >= 700) {
      cardWidth = (screenWidth - 250 - 48 - 24) / 3; // 3 cards
    } else {
      cardWidth = (screenWidth - 48 - 12) / 2; // 2 cards
    }
    cardWidth = cardWidth.clamp(140, 250); // Min 140, max 250
    
    return Container(
      width: cardWidth,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.adminTextPrimary)),
                Text(title, style: GoogleFonts.inter(fontSize: 10, color: AppColors.adminTextSecondary, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection() {
    double maxY = _weeklyScanData.reduce((a, b) => a > b ? a : b);
    maxY = maxY == 0 ? 10 : maxY + 5;

    return Container(
      height: 500, // Tăng chiều cao lên chút
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Thống kê Lượt quét", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.adminTextPrimary)),
          const SizedBox(height: 30),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(getTooltipColor: (_) => AppColors.kpiBlue),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final date = DateTime.now().subtract(Duration(days: 6 - value.toInt()));
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(DateFormat('dd/MM').format(date), style: GoogleFonts.inter(fontSize: 10, color: AppColors.adminTextSecondary)),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.adminBorder, strokeWidth: 1)),
                barGroups: _weeklyScanData.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value,
                        color: AppColors.kpiBlue,
                        width: 24,
                        borderRadius: BorderRadius.circular(4),
                        backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: AppColors.adminBackground)
                      )
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- PHẦN NÀY ĐÃ ĐƯỢC NÂNG CẤP MẠNH MẼ ---
  Widget _buildBlockchainFeed() {
    return Container(
      height: 500, // Khớp chiều cao với biểu đồ bên cạnh
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Giao dịch Blockchain", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.adminTextPrimary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.green)),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    const Text("REAL-TIME", style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('verifications')
                  .orderBy('verifiedAt', descending: true)
                  .limit(20)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text("Chưa có giao dịch"));

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(height: 24, thickness: 0.5, color: AppColors.adminBorder),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final bool isAuthentic = data['isAuthentic'] == true;
                    
                    return Row(
                      children: [
                        // Icon dẫn đầu
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isAuthentic ? Colors.blue.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                            shape: BoxShape.circle
                          ),
                          child: Icon(Icons.qr_code_2, size: 20, color: isAuthentic ? Colors.blue : Colors.orange),
                        ),
                        const SizedBox(width: 12),
                        
                        // Thông tin User & Hash
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${data['productName'] ?? 'Sản phẩm'}",
                                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.adminTextPrimary),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${data['userName'] ?? 'Guest'}",
                                style: GoogleFonts.inter(fontSize: 11, color: AppColors.adminTextSecondary),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        
                        // BADGE TRẠNG THÁI (PHẦN QUAN TRỌNG NHẤT BẠN YÊU CẦU)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isAuthentic ? AppColors.adminSuccess : AppColors.kpiRed, // Nền đặc
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isAuthentic ? "HỢP LỆ" : "GIẢ MẠO",
                            style: GoogleFonts.inter(
                              color: Colors.white, 
                              fontWeight: FontWeight.bold, 
                              fontSize: 10
                            ),
                          ),
                        )
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBrandsSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.kpiBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.trending_up, color: AppColors.kpiBlue, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                "Top 5 Doanh Nghiệp",
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_topBrands.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Chưa có dữ liệu')))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _topBrands.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final brand = _topBrands[index];
                final rank = index + 1;
                Color rankColor = rank == 1 ? Colors.amber : (rank == 2 ? Colors.grey : Colors.brown);
                
                return Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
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
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${brand['scans']} lượt quét',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.adminTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.kpiBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${brand['scans']}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: AppColors.kpiBlue,
                          fontSize: 13,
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

  Widget _buildSuspiciousProductsSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.kpiRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber, color: AppColors.kpiRed, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                "Sản Phẩm Nghi Ngờ",
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.adminTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_suspiciousProducts.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Không có cảnh báo')))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _suspiciousProducts.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final product = _suspiciousProducts[index];
                final timeStr = product['verifiedAt'] != null
                    ? DateFormat('dd/MM HH:mm').format((product['verifiedAt'] as Timestamp).toDate())
                    : 'N/A';
                
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.dangerous, color: AppColors.kpiRed, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              product['productName'],
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.adminTextPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Serial: ${product['serialNumber']}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.adminTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              product['location'],
                              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[600]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            timeStr,
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}