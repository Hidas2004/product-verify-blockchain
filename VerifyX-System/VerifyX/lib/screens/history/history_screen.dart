import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../home/pages/verification_result_page.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedFilter = 'all'; // all, authentic, fake

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final userId = authProvider.userModel?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // App Bar
          _buildAppBar(),
          
          // Filter Tabs
          SliverToBoxAdapter(
            child: _buildFilterTabs(),
          ),
          
          // History List
          userId == null
              ? _buildLoginPrompt()
              : _buildHistoryList(userId),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 110,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: const Color(0xFF4CAF50),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(56, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Lịch sử xác thực',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Xem lại các sản phẩm bạn đã quét',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(4),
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
      child: Row(
        children: [
          _buildFilterTab('Tất cả', 'all', Icons.list_alt),
          _buildFilterTab('Chính hãng', 'authentic', Icons.verified),
          _buildFilterTab('Cảnh báo', 'fake', Icons.warning_amber),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, String value, IconData icon) {
    final isSelected = _selectedFilter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.grey[600],
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[600],
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.login, size: 48, color: Colors.grey[400]),
            ),
            const SizedBox(height: 20),
            Text(
              'Vui lòng đăng nhập',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Đăng nhập để xem lịch sử xác thực',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList(String userId) {
    // Chỉ query đơn giản với userId, không cần composite index
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      sliver: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('verifications')
            .where('userId', isEqualTo: userId)
            .orderBy('verifiedAt', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
              ),
            );
          }

          if (snapshot.hasError) {
            // Nếu vẫn lỗi index, thử query không có orderBy
            return _buildHistoryListFallback(userId);
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return SliverFillRemaining(
              child: _buildEmptyState(),
            );
          }

          // Lọc phía client thay vì server
          var verifications = snapshot.data!.docs;
          
          if (_selectedFilter == 'authentic') {
            verifications = verifications.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['isAuthentic'] == true;
            }).toList();
          } else if (_selectedFilter == 'fake') {
            verifications = verifications.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['isAuthentic'] != true;
            }).toList();
          }

          if (verifications.isEmpty) {
            return SliverFillRemaining(
              child: _buildEmptyState(),
            );
          }
          
          // Group by date
          final groupedVerifications = _groupByDate(verifications);

          return SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final entry = groupedVerifications.entries.elementAt(index);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Header
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    // Items for this date
                    ...entry.value.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildHistoryCard(data, doc.id);
                    }),
                  ],
                );
              },
              childCount: groupedVerifications.length,
            ),
          );
        },
      ),
    );
  }

  // Fallback nếu query có orderBy vẫn lỗi index
  Widget _buildHistoryListFallback(String userId) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      sliver: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('verifications')
            .where('userId', isEqualTo: userId)
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
              ),
            );
          }

          if (snapshot.hasError) {
            return SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      'Có lỗi xảy ra',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return SliverFillRemaining(
              child: _buildEmptyState(),
            );
          }

          // Sắp xếp phía client
          var verifications = snapshot.data!.docs.toList();
          verifications.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTime = aData['verifiedAt'] as Timestamp?;
            final bTime = bData['verifiedAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime); // Descending
          });
          
          // Lọc phía client
          if (_selectedFilter == 'authentic') {
            verifications = verifications.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['isAuthentic'] == true;
            }).toList();
          } else if (_selectedFilter == 'fake') {
            verifications = verifications.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['isAuthentic'] != true;
            }).toList();
          }

          if (verifications.isEmpty) {
            return SliverFillRemaining(
              child: _buildEmptyState(),
            );
          }
          
          // Group by date
          final groupedVerifications = _groupByDate(verifications);

          return SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final entry = groupedVerifications.entries.elementAt(index);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Header
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    // Items for this date
                    ...entry.value.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildHistoryCard(data, doc.id);
                    }),
                  ],
                );
              },
              childCount: groupedVerifications.length,
            ),
          );
        },
      ),
    );
  }

  Map<String, List<DocumentSnapshot>> _groupByDate(List<DocumentSnapshot> docs) {
    final Map<String, List<DocumentSnapshot>> grouped = {};
    
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final verifiedAt = data['verifiedAt'];
      
      DateTime date;
      if (verifiedAt is Timestamp) {
        date = verifiedAt.toDate();
      } else {
        date = DateTime.now();
      }
      
      final dateKey = _formatDateHeader(date);
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(doc);
    }
    
    return grouped;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);
    
    if (dateOnly == today) {
      return 'Hôm nay';
    } else if (dateOnly == yesterday) {
      return 'Hôm qua';
    } else if (now.difference(date).inDays < 7) {
      return '${now.difference(date).inDays} ngày trước';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildEmptyState() {
    String message = 'Chưa có lịch sử xác thực';
    String subMessage = 'Quét mã QR hoặc nhập mã sản phẩm để bắt đầu';
    IconData icon = Icons.qr_code_scanner;

    if (_selectedFilter == 'authentic') {
      message = 'Chưa có sản phẩm chính hãng';
      subMessage = 'Các sản phẩm chính hãng sẽ hiển thị ở đây';
      icon = Icons.verified;
    } else if (_selectedFilter == 'fake') {
      message = 'Không có cảnh báo';
      subMessage = 'Rất tốt! Bạn chưa gặp sản phẩm đáng ngờ nào';
      icon = Icons.shield;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 60, color: Colors.grey[400]),
          ),
          const SizedBox(height: 20),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subMessage,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> data, String docId) {
    final isAuthentic = data['isAuthentic'] ?? false;
    final productName = data['productName'] ?? 'Sản phẩm không xác định';
    final serialNumber = data['serialNumber'] ?? '';
    final verificationMethod = data['verificationMethod'] ?? 'serial';
    final warningType = data['warningType'] ?? 'NONE';
    final result = data['result'] ?? (isAuthentic ? 'authentic' : 'fake');
    
    // Parse time
    String timeStr = '';
    if (data['verifiedAt'] != null) {
      DateTime date;
      if (data['verifiedAt'] is Timestamp) {
        date = (data['verifiedAt'] as Timestamp).toDate();
      } else {
        date = DateTime.now();
      }
      timeStr = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }

    // Determine status
    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (result == 'suspicious' || warningType == 'MULTIPLE_USERS' || warningType == 'TOO_MANY_SCANS') {
      statusColor = Colors.orange;
      statusText = 'Đáng ngờ';
      statusIcon = Icons.warning_amber;
    } else if (isAuthentic) {
      statusColor = const Color(0xFF4CAF50);
      statusText = 'Chính hãng';
      statusIcon = Icons.verified;
    } else {
      statusColor = Colors.red;
      statusText = 'Giả mạo';
      statusIcon = Icons.dangerous;
    }

    return GestureDetector(
      onTap: () => _showDetailBottomSheet(data, docId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Product Image Placeholder
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      verificationMethod == 'qr' ? Icons.qr_code : Icons.tag,
                      color: statusColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Product Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          productName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3436),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.tag, size: 12, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                serialNumber,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  fontFamily: 'monospace',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 12, color: Colors.grey[400]),
                            const SizedBox(width: 4),
                            Text(
                              timeStr,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              verificationMethod == 'qr' ? Icons.qr_code_scanner : Icons.keyboard,
                              size: 12,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              verificationMethod == 'qr' ? 'Quét QR' : 'Nhập mã',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Warning banner if suspicious
            if (warningType != 'NONE' && warningType != 'FIRST_SCAN' && warningType != 'OWNER_RESCAN')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getWarningMessage(warningType),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _navigateToProductDetail(Map<String, dynamic> data) {
    final isAuthentic = data['isAuthentic'] ?? false;
    final serialNumber = data['serialNumber'] ?? '';
    final warningType = data['warningType'] ?? 'NONE';
    final warningMessage = data['warningMessage'] ?? '';
    final history = data['history'] as List<dynamic>? ?? [];
    
    // Build product info from saved data
    final productInfo = <String, dynamic>{
      'name': data['productName'] ?? 'Sản phẩm không xác định',
      'brand': data['brandName'] ?? data['brandId'] ?? '',
      'serialNumber': serialNumber,
      'manufacturingDate': data['manufacturingDate'],
      'expiryDate': data['expiryDate'],
      'blockchainHash': data['blockchainHash'],
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VerificationResultPage(
          isAuthentic: isAuthentic,
          batchId: serialNumber,
          history: history,
          productInfo: productInfo,
          warningType: warningType != 'NONE' ? warningType : null,
          warningMessage: warningMessage.isNotEmpty ? warningMessage : null,
          hasSuspiciousActivity: warningType == 'MULTIPLE_USERS' || warningType == 'TOO_MANY_SCANS',
        ),
      ),
    );
  }

  String _getWarningMessage(String warningType) {
    switch (warningType) {
      case 'MULTIPLE_USERS':
        return 'Nhiều người khác đã quét sản phẩm này';
      case 'TOO_MANY_SCANS':
        return 'Sản phẩm được quét quá nhiều lần trong 24h';
      case 'ALREADY_SCANNED':
        return 'Sản phẩm đã được quét trước đó';
      default:
        return '';
    }
  }

  void _showDetailBottomSheet(Map<String, dynamic> data, String docId) {
    final isAuthentic = data['isAuthentic'] ?? false;
    final productName = data['productName'] ?? 'Sản phẩm không xác định';
    final serialNumber = data['serialNumber'] ?? '';
    final brandId = data['brandId'] ?? '';
    final blockchainVerified = data['blockchainVerified'] ?? false;
    final blockchainHash = data['blockchainHash'] ?? '';
    final warningType = data['warningType'] ?? 'NONE';
    final result = data['result'] ?? (isAuthentic ? 'authentic' : 'fake');

    // Parse time
    DateTime? verifiedAt;
    if (data['verifiedAt'] is Timestamp) {
      verifiedAt = (data['verifiedAt'] as Timestamp).toDate();
    }

    // Status
    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (result == 'suspicious') {
      statusColor = Colors.orange;
      statusText = 'Đáng ngờ';
      statusIcon = Icons.warning_amber;
    } else if (isAuthentic) {
      statusColor = const Color(0xFF4CAF50);
      statusText = 'Chính hãng';
      statusIcon = Icons.verified;
    } else {
      statusColor = Colors.red;
      statusText = 'Giả mạo';
      statusIcon = Icons.dangerous;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Header
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(statusIcon, size: 40, color: statusColor),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                            if (warningType != 'NONE' && warningType != 'FIRST_SCAN')
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _getWarningMessage(warningType),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.orange,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Product Info
                      const Text(
                        'Thông tin sản phẩm',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D3436),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      _buildDetailRow(Icons.inventory_2, 'Tên sản phẩm', productName),
                      _buildDetailRow(Icons.tag, 'Mã sản phẩm', serialNumber),
                      if (brandId.isNotEmpty)
                        _buildDetailRow(Icons.store, 'Thương hiệu', brandId),
                      
                      const SizedBox(height: 20),
                      
                      // Verification Info
                      const Text(
                        'Thông tin xác thực',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D3436),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      if (verifiedAt != null)
                        _buildDetailRow(
                          Icons.calendar_today,
                          'Thời gian',
                          '${verifiedAt.day}/${verifiedAt.month}/${verifiedAt.year} ${verifiedAt.hour}:${verifiedAt.minute.toString().padLeft(2, '0')}',
                        ),
                      _buildDetailRow(
                        Icons.verified_user,
                        'Blockchain',
                        blockchainVerified ? 'Đã xác thực' : 'Chưa xác thực',
                      ),
                      if (blockchainHash.isNotEmpty)
                        _buildDetailRow(
                          Icons.fingerprint,
                          'Hash',
                          blockchainHash.length > 20
                              ? '${blockchainHash.substring(0, 20)}...'
                              : blockchainHash,
                        ),
                      
                      const SizedBox(height: 30),
                      
                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _navigateToProductDetail(data);
                          },
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Xem chi tiết sản phẩm'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: Colors.grey[600]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2D3436),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
