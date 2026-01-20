import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';

class UserDetailPage extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const UserDetailPage({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;
  int _totalScans = 0;
  int _totalProducts = 0;
  int _totalBatches = 0;
  List<Map<String, dynamic>> _recentActivity = [];
  bool _isAccountLocked = false;

  @override
  void initState() {
    super.initState();
    _isAccountLocked = widget.userData['isLocked'] ?? false;
    _loadUserDetails();
  }

  Future<void> _loadUserDetails() async {
    try {
      final userType = widget.userData['userType'] ?? 'consumer';

      if (userType == 'brand') {
        // Load brand statistics
        final products = await _firestore
            .collection('products')
            .where('brandId', isEqualTo: widget.userId)
            .count()
            .get();
        
        final batches = await _firestore
            .collection('batches')
            .where('brandId', isEqualTo: widget.userId)
            .count()
            .get();
        
        final scans = await _firestore
            .collection('verifications')
            .where('brandId', isEqualTo: widget.userId)
            .count()
            .get();

        _totalProducts = products.count ?? 0;
        _totalBatches = batches.count ?? 0;
        _totalScans = scans.count ?? 0;
      } else {
        // Load consumer statistics
        final scans = await _firestore
            .collection('verifications')
            .where('userId', isEqualTo: widget.userId)
            .count()
            .get();
        
        _totalScans = scans.count ?? 0;
      }

      // Load recent activity
      final activity = await _firestore
          .collection('verifications')
          .where(userType == 'brand' ? 'brandId' : 'userId', isEqualTo: widget.userId)
          .orderBy('verifiedAt', descending: true)
          .limit(10)
          .get();

      _recentActivity = activity.docs.map((doc) {
        final data = doc.data();
        return {
          'productName': data['productName'] ?? 'Unknown',
          'result': data['result'] ?? 'unknown',
          'verifiedAt': data['verifiedAt'],
          'location': data['location'] ?? 'Unknown',
        };
      }).toList();

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error loading user details: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAccountLock() async {
    try {
      await _firestore.collection('users').doc(widget.userId).update({
        'isLocked': !_isAccountLocked,
      });
      
      setState(() => _isAccountLocked = !_isAccountLocked);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isAccountLocked ? 'Đã khóa tài khoản' : 'Đã mở khóa tài khoản'),
            backgroundColor: _isAccountLocked ? Colors.red : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userType = widget.userData['userType'] ?? 'consumer';
    final isBrand = userType == 'brand';

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        backgroundColor: AppColors.adminSurface,
        title: Text(
          'Chi tiết người dùng',
          style: GoogleFonts.inter(color: AppColors.adminTextPrimary),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isAccountLocked ? Icons.lock : Icons.lock_open,
              color: _isAccountLocked ? Colors.red : Colors.green,
            ),
            onPressed: _toggleAccountLock,
            tooltip: _isAccountLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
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
                  // User Info Card
                  _buildUserInfoCard(isBrand),
                  const SizedBox(height: 24),

                  // Statistics
                  if (isBrand) _buildBrandStats() else _buildConsumerStats(),
                  const SizedBox(height: 24),

                  // Recent Activity
                  _buildRecentActivity(),
                ],
              ),
            ),
    );
  }

  Widget _buildUserInfoCard(bool isBrand) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.kpiBlue.withOpacity(0.1),
            backgroundImage: widget.userData['photoURL'] != null
                ? NetworkImage(widget.userData['photoURL'])
                : null,
            child: widget.userData['photoURL'] == null
                ? Text(
                    (widget.userData['displayName'] ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.kpiBlue,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.userData['displayName'] ?? 'Unknown',
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminTextPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: isBrand ? AppColors.kpiOrange.withOpacity(0.1) : AppColors.kpiBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isBrand ? 'BRAND' : 'CONSUMER',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isBrand ? AppColors.kpiOrange : AppColors.kpiBlue,
                        ),
                      ),
                    ),
                    if (_isAccountLocked) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'LOCKED',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.email, widget.userData['email'] ?? 'N/A'),
                if (widget.userData['phoneNumber'] != null)
                  _buildInfoRow(Icons.phone, widget.userData['phoneNumber']),
                if (isBrand && widget.userData['brandAddress'] != null)
                  _buildInfoRow(Icons.location_on, widget.userData['brandAddress']),
                _buildInfoRow(
                  Icons.calendar_today,
                  'Tham gia: ${_formatDate(widget.userData['createdAt'])}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.adminTextSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.adminTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandStats() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Sản phẩm',
            '$_totalProducts',
            Icons.inventory_2,
            AppColors.kpiBlue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Lô hàng',
            '$_totalBatches',
            Icons.layers,
            AppColors.kpiOrange,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Lượt quét',
            '$_totalScans',
            Icons.qr_code_scanner,
            AppColors.kpiPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildConsumerStats() {
    return _buildStatCard(
      'Tổng lượt quét',
      '$_totalScans',
      Icons.qr_code_scanner,
      AppColors.kpiBlue,
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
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

  Widget _buildRecentActivity() {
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
            'Hoạt động gần đây',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.adminTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (_recentActivity.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Chưa có hoạt động'),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentActivity.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final activity = _recentActivity[index];
                final result = activity['result'] ?? 'unknown';
                final isAuthentic = result == 'authentic';
                final timeStr = activity['verifiedAt'] != null
                    ? DateFormat('dd/MM/yyyy HH:mm').format(
                        (activity['verifiedAt'] as Timestamp).toDate(),
                      )
                    : 'N/A';

                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isAuthentic
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isAuthentic ? Icons.check_circle : Icons.warning,
                        color: isAuthentic ? Colors.green : Colors.red,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity['productName'],
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.adminTextPrimary,
                            ),
                          ),
                          Text(
                            activity['location'],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.adminTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      timeStr,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.adminTextSecondary,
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

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      if (date is Timestamp) {
        return DateFormat('dd/MM/yyyy').format(date.toDate());
      } else if (date is String) {
        return DateFormat('dd/MM/yyyy').format(DateTime.parse(date));
      }
    } catch (e) {
      return 'N/A';
    }
    return 'N/A';
  }
}
