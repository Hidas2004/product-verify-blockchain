import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../pages/brand_verification_detail_page.dart';

class AdminBrandVerificationTab extends StatefulWidget {
  const AdminBrandVerificationTab({super.key});

  @override
  State<AdminBrandVerificationTab> createState() => _AdminBrandVerificationTabState();
}

class _AdminBrandVerificationTabState extends State<AdminBrandVerificationTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedFilter = 'pending'; // 'pending', 'approved', 'rejected', 'all'
  
  // Statistics
  int _pendingCount = 0;
  int _approvedCount = 0;
  int _rejectedCount = 0;
  int _suspendedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      // Lấy cả 'Brand' (cũ) và 'brand' (mới)
      final brandsSnapshot = await _firestore
          .collection('users')
          .where('userType', whereIn: ['brand', 'Brand'])
          .get();

      debugPrint('📊 Total brands found: ${brandsSnapshot.docs.length}');

      int pending = 0;
      int approved = 0;
      int rejected = 0;
      int suspended = 0;

      for (var doc in brandsSnapshot.docs) {
        final data = doc.data();
        final status = data['accountStatus'] ?? 'pending';
        debugPrint('Brand ${doc.id}: status=$status, hasAccountStatus=${data.containsKey('accountStatus')}');
        
        switch (status) {
          case 'pending':
            pending++;
            break;
          case 'approved':
            approved++;
            break;
          case 'rejected':
            rejected++;
            break;
          case 'suspended':
            suspended++;
            break;
        }
      }

      debugPrint('📊 Stats - Pending: $pending, Approved: $approved, Rejected: $rejected, Suspended: $suspended');

      if (mounted) {
        setState(() {
          _pendingCount = pending;
          _approvedCount = approved;
          _rejectedCount = rejected;
          _suspendedCount = suspended;
        });
      }
    } catch (e) {
      debugPrint('Error loading statistics: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lấy tất cả users rồi filter brand ở client-side
    Query query = _firestore.collection('users');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.verified_user, size: 32, color: AppColors.kpiBlue),
              const SizedBox(width: 12),
              Text(
                'Xét duyệt Doanh nghiệp',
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
            'Kiểm tra và phê duyệt các doanh nghiệp đăng ký vào hệ thống',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.adminTextSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Statistics Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Chờ duyệt',
                  _pendingCount,
                  Icons.pending_actions,
                  Colors.orange,
                  'pending',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Đã duyệt',
                  _approvedCount,
                  Icons.check_circle,
                  Colors.green,
                  'approved',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Từ chối',
                  _rejectedCount,
                  Icons.cancel,
                  Colors.red,
                  'rejected',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Tạm khóa',
                  _suspendedCount,
                  Icons.block,
                  Colors.grey,
                  'suspended',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Filter Tabs
          Container(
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
                    Text(
                      'Danh sách doanh nghiệp',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminTextPrimary,
                      ),
                    ),
                    const Spacer(),
                    _buildFilterChip('Chờ duyệt', 'pending', Colors.orange),
                    const SizedBox(width: 8),
                    _buildFilterChip('Đã duyệt', 'approved', Colors.green),
                    const SizedBox(width: 8),
                    _buildFilterChip('Từ chối', 'rejected', Colors.red),
                    const SizedBox(width: 8),
                    _buildFilterChip('Tất cả', 'all', Colors.blue),
                    const SizedBox(width: 16),
                    IconButton(
                      onPressed: _loadStatistics,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Làm mới',
                    ),
                  ],
                ),
                const Divider(height: 32),
                StreamBuilder<QuerySnapshot>(
                  stream: query.snapshots(),
                  builder: (context, snapshot) {
                    // Xử lý lỗi
                    if (snapshot.hasError) {
                      debugPrint('❌ Firestore Error: ${snapshot.error}');
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              const Icon(Icons.error, size: 64, color: Colors.red),
                              const SizedBox(height: 16),
                              Text('Lỗi: ${snapshot.error}'),
                            ],
                          ),
                        ),
                      );
                    }
                    
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.business_outlined,
                                size: 64,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Không có doanh nghiệp nào',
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

                    // Filter ở client-side để bao gồm cả brand không có accountStatus
                    final allDocs = snapshot.data!.docs;
                    
                    // Chỉ lấy brand accounts (cả 'brand' và 'Brand')
                    final brandDocs = allDocs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final userType = data['userType'] ?? '';
                      return userType == 'brand' || userType == 'Brand';
                    }).toList();
                    
                    // Filter theo status
                    final filteredDocs = _selectedFilter == 'all' 
                        ? brandDocs
                        : brandDocs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final status = data['accountStatus'] ?? 'pending';
                            return status == _selectedFilter;
                          }).toList();

                    debugPrint('🔍 Filter: $_selectedFilter, Total brands: ${brandDocs.length}, Filtered: ${filteredDocs.length}');

                    if (filteredDocs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.business_outlined,
                                size: 64,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Không có doanh nghiệp nào',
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

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredDocs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final doc = filteredDocs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        return _buildBrandListItem(doc.id, data);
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
      onTap: () => setState(() => _selectedFilter = filter),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey[200]!,
            width: 2,
          ),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.adminTextSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(icon, color: color, size: 24),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              count.toString(),
              style: GoogleFonts.inter(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.adminTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, Color color) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = value);
      },
      selectedColor: color.withOpacity(0.2),
      checkmarkColor: color,
      labelStyle: GoogleFonts.inter(
        color: isSelected ? color : AppColors.adminTextSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }

  Widget _buildBrandListItem(String brandId, Map<String, dynamic> data) {
    try {
      final brandName = data['brandName']?.toString() ?? data['displayName']?.toString() ?? 'N/A';
      final email = data['email']?.toString() ?? 'N/A';
      final status = data['accountStatus']?.toString() ?? 'pending';
      
      // Xử lý createdAt an toàn
      DateTime createdAt = DateTime.now();
      try {
        if (data['createdAt'] != null) {
          if (data['createdAt'] is String) {
            createdAt = DateTime.parse(data['createdAt']);
          } else if (data['createdAt'] is Timestamp) {
            createdAt = (data['createdAt'] as Timestamp).toDate();
          }
        }
      } catch (e) {
        debugPrint('Error parsing createdAt: $e');
      }
      
      final taxCode = data['taxCode']?.toString() ?? '';

      Color statusColor;
      IconData statusIcon;
      String statusText;

      switch (status) {
        case 'approved':
          statusColor = Colors.green;
          statusIcon = Icons.check_circle;
          statusText = 'Đã duyệt';
          break;
        case 'rejected':
          statusColor = Colors.red;
          statusIcon = Icons.cancel;
          statusText = 'Từ chối';
          break;
        case 'suspended':
          statusColor = Colors.grey;
          statusIcon = Icons.block;
          statusText = 'Tạm khóa';
          break;
        default:
          statusColor = Colors.orange;
          statusIcon = Icons.pending_actions;
          statusText = 'Chờ duyệt';
      }

      return Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.1),
            child: Icon(Icons.business, color: statusColor),
          ),
          title: Text(
            brandName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text('Email: $email'),
              if (taxCode.isNotEmpty) Text('MST: $taxCode'),
              Text('Đăng ký: ${DateFormat('dd/MM/yyyy').format(createdAt)}'),
            ],
          ),
          trailing: Chip(
            label: Text(statusText, style: TextStyle(color: statusColor, fontSize: 12)),
            backgroundColor: statusColor.withOpacity(0.1),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BrandVerificationDetailPage(
                  brandId: brandId,
                  brandData: data,
                  onStatusChanged: _loadStatistics,
                ),
              ),
            );
          },
        ),
      );
    } catch (e) {
      debugPrint('Error building brand item: $e');
      return Card(
        child: ListTile(
          leading: const Icon(Icons.error, color: Colors.red),
          title: Text('Lỗi hiển thị: $brandId'),
          subtitle: Text('$e'),
        ),
      );
    }
  }
}
