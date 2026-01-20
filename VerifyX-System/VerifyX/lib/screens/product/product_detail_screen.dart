import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart' as app_auth;

class ProductDetailScreen extends StatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('products')
            .doc(widget.productId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _buildError('Không tìm thấy sản phẩm');
          }

          final product = snapshot.data!.data() as Map<String, dynamic>;
          
          return _buildContent(context, product);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, Map<String, dynamic> product) {
    return CustomScrollView(
      slivers: [
        _buildAppBar(context, product),
        SliverToBoxAdapter(
          child: Column(
            children: [
              _buildImageSection(product),
              _buildProductHeaderInfo(product),
              const SizedBox(height: 16),
              _buildTabBarSection(product),
              const SizedBox(height: 16),
              _buildProductReviewSection(product),
              const SizedBox(height: 16),
              _buildVerificationSection(product),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar(BuildContext context, Map<String, dynamic> product) {
    return SliverAppBar(
      expandedHeight: 60,
      pinned: true,
      backgroundColor: const Color(0xFF4CAF50),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Chi tiết sản phẩm',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        titlePadding: const EdgeInsets.only(bottom: 16),
      ),
    );
  }

  Widget _buildImageSection(Map<String, dynamic> product) {
    return Container(
      width: double.infinity,
      height: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: product['imageUrl'] != null && product['imageUrl'].toString().isNotEmpty
          ? Image.network(
              product['imageUrl'],
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(),
            )
          : _buildImagePlaceholder(),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey[100],
      child: const Center(
        child: Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
      ),
    );
  }

  // Product Header: Tên + Barcode nhỏ gọn với Rating real-time
  Widget _buildProductHeaderInfo(Map<String, dynamic> product) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('productId', isEqualTo: widget.productId)
          .snapshots(),
      builder: (context, snapshot) {
        final reviews = snapshot.hasData ? snapshot.data!.docs : [];
        
        // Tính average rating
        double avgRating = 0;
        if (reviews.isNotEmpty) {
          final totalRating = reviews.fold<int>(0, (sum, doc) {
            final data = doc.data() as Map<String, dynamic>;
            return sum + (data['rating'] as int? ?? 0);
          });
          avgRating = totalRating / reviews.length;
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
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
              // Tên sản phẩm - nhỏ hơn
              Text(
                product['name'] ?? 'N/A',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C3E50),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              
              // Liên hệ và Rating trên cùng 1 hàng - Dynamic
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Liên hệ để xem giá - nhỏ hơn
                  Text(
                    'Liên hệ để xem giá',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  
                  // Rating - Dynamic với số sao thực
                  Row(
                    children: [
                      ...List.generate(5, (i) {
                        final starValue = i + 1;
                        return Icon(
                          starValue <= avgRating.round() ? Icons.star : Icons.star_border,
                          size: 14,
                          color: Colors.orange,
                        );
                      }),
                      const SizedBox(width: 4),
                      Text(
                        "(${avgRating > 0 ? avgRating.toStringAsFixed(1) : '0'}/5)",
                        style: TextStyle(color: Colors.grey[600], fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Barcode - nhỏ gọn hơn
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.qr_code_2, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      product['serialNumber'] ?? 'N/A',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Colors.grey[800],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // TabBar Section: 2 tabs như mẫu
  Widget _buildTabBarSection(Map<String, dynamic> product) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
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
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.green,
              unselectedLabelColor: Colors.grey[600],
              indicatorColor: Colors.green,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
              tabs: const [
                Tab(text: 'Thông tin doanh nghiệp'),
                Tab(text: 'Thông tin sản phẩm'),
              ],
            ),
          ),
          SizedBox(
            height: 400,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBrandInfoTab(product['brandId']),
                _buildProductInfoTab(product),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tab 1: Thông tin doanh nghiệp - Real-time update với StreamBuilder
  Widget _buildBrandInfoTab(String? brandId) {
    if (brandId == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            "Không có thông tin doanh nghiệp",
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(brandId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                "Không tìm thấy thông tin doanh nghiệp",
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ),
          );
        }

        final brandInfo = snapshot.data!.data() as Map<String, dynamic>;
        final brandName = brandInfo['brandName'] ?? brandInfo['displayName'];
        final address = brandInfo['brandAddress'];
        final phone = brandInfo['phoneNumber'];
        final email = brandInfo['email'];
        final description = brandInfo['brandDescription'];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tên công ty
              if (brandName != null && brandName.toString().isNotEmpty) ...[
                Text(
                  brandName.toString().toUpperCase(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              // Giới thiệu
              if (description != null && description.toString().isNotEmpty) ...[
                _buildCompactInfoRow(Icons.info_outline, "Giới thiệu", description.toString()),
                const SizedBox(height: 12),
              ],
              
              // Địa chỉ
              if (address != null && address.toString().isNotEmpty) ...[
                _buildCompactInfoRow(Icons.location_on, "Địa chỉ", address.toString()),
                const SizedBox(height: 12),
              ],
              
              // Điện thoại
              if (phone != null && phone.toString().isNotEmpty) ...[
                _buildCompactInfoRow(Icons.phone, "Điện thoại", phone.toString()),
                const SizedBox(height: 12),
              ],
              
              // Email
              if (email != null && email.toString().isNotEmpty) ...[
                _buildCompactInfoRow(Icons.email, "Email", email.toString()),
              ],

              // Nếu không có thông tin gì
              if ((brandName == null || brandName.toString().isEmpty) &&
                  (description == null || description.toString().isEmpty) &&
                  (address == null || address.toString().isEmpty) &&
                  (phone == null || phone.toString().isEmpty) &&
                  (email == null || email.toString().isEmpty))
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      "Chưa có thông tin chi tiết",
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Tab 2: Thông tin sản phẩm
  Widget _buildProductInfoTab(Map<String, dynamic> product) {
    final category = product['category'];
    final brandId = product['brandId'];
    final description = product['description'];
    final mfgDate = product['manufacturingDate'];
    final expDate = product['expiryDate'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ngành hàng
          if (category != null && category.toString().isNotEmpty) ...[
            _buildCompactInfoRow(Icons.category, "Ngành hàng", category.toString()),
            const SizedBox(height: 12),
          ],
          
          // Thương hiệu - Load real-time từ brandId
          if (brandId != null && brandId.toString().isNotEmpty) ...[
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(brandId)
                  .snapshots(),
              builder: (context, snapshot) {
                String brandName = 'Đang tải...';
                if (snapshot.hasData && snapshot.data!.exists) {
                  final brandData = snapshot.data!.data() as Map<String, dynamic>;
                  brandName = brandData['brandName'] ?? brandData['displayName'] ?? 'Không rõ';
                }
                return Column(
                  children: [
                    _buildCompactInfoRow(Icons.verified, "Thương hiệu", brandName),
                    const SizedBox(height: 12),
                  ],
                );
              },
            ),
          ],

          // Ngày sản xuất
          if (mfgDate != null) ...[
            _buildCompactInfoRow(Icons.calendar_today, "Ngày sản xuất", _formatDate(mfgDate)),
            const SizedBox(height: 12),
          ],

          // Ngày hết hạn
          if (expDate != null) ...[
            _buildCompactInfoRow(Icons.event_busy, "Ngày hết hạn", _formatDate(expDate)),
            const SizedBox(height: 12),
          ],
          
          // Mô tả
          if (description != null && description.toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              "Mô tả sản phẩm",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description.toString(),
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ],

          // Nếu không có thông tin gì
          if ((category == null || category.toString().isEmpty) &&
              (brandId == null || brandId.toString().isEmpty) &&
              (description == null || description.toString().isEmpty) &&
              mfgDate == null && expDate == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "Chưa có thông tin chi tiết",
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Widget gọn gàng cho cả 2 tab
  Widget _buildCompactInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.green[700]),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }



  // Phần đánh giá sản phẩm - Có thể tương tác với hiển thị real-time
  Widget _buildProductReviewSection(Map<String, dynamic> product) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('productId', isEqualTo: widget.productId)
          // .orderBy('createdAt', descending: true) // TODO: Uncomment sau khi deploy index
          .snapshots(),
      builder: (context, snapshot) {
        // Lấy reviews và sort manually trong khi chờ index
        var reviews = snapshot.hasData ? snapshot.data!.docs : [];
        if (reviews.isNotEmpty) {
          reviews = reviews.toList()
            ..sort((a, b) {
              final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
              final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
              if (aTime == null || bTime == null) return 0;
              return bTime.compareTo(aTime); // Descending order
            });
        }
        
        // Tính average rating
        double avgRating = 0;
        if (reviews.isNotEmpty) {
          final totalRating = reviews.fold<int>(0, (sum, doc) {
            final data = doc.data() as Map<String, dynamic>;
            return sum + (data['rating'] as int? ?? 0);
          });
          avgRating = totalRating / reviews.length;
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Đánh giá sản phẩm',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ),
              const Divider(height: 1),
              
              // Rating summary - Dynamic
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          ...List.generate(5, (i) {
                            final starValue = i + 1;
                            return Icon(
                              starValue <= avgRating.round() ? Icons.star : Icons.star_border,
                              size: 18,
                              color: Colors.orange,
                            );
                          }),
                          const SizedBox(width: 8),
                          Text(
                            "(${avgRating.toStringAsFixed(1)}/5) (${reviews.length} đánh giá)",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              
              // Reviews list - Với phân trang
              if (reviews.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Chưa có nhận xét cho sản phẩm này',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: reviews.length > 10 ? 10 : reviews.length,
                  separatorBuilder: (context, index) => const Divider(height: 24),
                  itemBuilder: (context, index) {
                    final reviewDoc = reviews[index];
                    final reviewData = reviewDoc.data() as Map<String, dynamic>;
                    final reviewId = reviewDoc.id;
                    return _buildReviewItem(context, reviewData, reviewId);
                  },
                ),
              
              // Show more button nếu có nhiều hơn 10 reviews
              if (reviews.length > 10)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton(
                    onPressed: () {
                      // TODO: Navigate to full reviews page
                    },
                    child: Text(
                      'Xem thêm ${reviews.length - 10} đánh giá',
                      style: const TextStyle(color: Colors.green),
                    ),
                  ),
                ),
              
              const Divider(height: 1),
              
              // Your review section - Interactive
              _ReviewInputSection(productId: widget.productId),
            ],
          ),
        );
      },
    );
  }

  // Widget hiển thị từng review với edit/delete
  Widget _buildReviewItem(BuildContext context, Map<String, dynamic> review, String reviewId) {
    final rating = review['rating'] as int? ?? 0;
    final comment = review['comment'] as String? ?? '';
    final userName = review['userName'] as String? ?? 'Người dùng';
    final userId = review['userId'] as String? ?? '';
    final createdAt = review['createdAt'] as Timestamp?;
    
    // Lấy current user
    final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);
    final currentUserId = authProvider.userModel?.uid ?? '';
    final isOwner = userId == currentUserId;
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.green,
          child: Text(
            userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        
        // Review content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name, stars and actions
              Row(
                children: [
                  Expanded(
                    child: Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  ...List.generate(5, (i) {
                    return Icon(
                      i < rating ? Icons.star : Icons.star_border,
                      size: 14,
                      color: Colors.orange,
                    );
                  }),
                  // Edit/Delete cho owner
                  if (isOwner) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert, size: 18, color: Colors.grey[600]),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditReviewDialog(context, reviewId, rating, comment);
                        } else if (value == 'delete') {
                          _deleteReview(context, reviewId);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 18, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('Chỉnh sửa'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 18, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Xóa'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              
              // Comment
              Text(
                comment,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              
              // Time
              if (createdAt != null)
                Text(
                  _formatReviewTime(createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // Dialog chỉnh sửa review
  void _showEditReviewDialog(BuildContext context, String reviewId, int currentRating, String currentComment) {
    int selectedRating = currentRating;
    final commentController = TextEditingController(text: currentComment);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Chỉnh sửa đánh giá'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Đánh giá:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedRating = starIndex;
                      });
                    },
                    child: Icon(
                      starIndex <= selectedRating ? Icons.star : Icons.star_border,
                      size: 28,
                      color: Colors.orange,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Bình luận',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (commentController.text.trim().isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('reviews')
                      .doc(reviewId)
                      .update({
                    'rating': selectedRating,
                    'comment': commentController.text.trim(),
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✓ Đã cập nhật đánh giá'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  // Xóa review
  Future<void> _deleteReview(BuildContext context, String reviewId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận'),
        content: const Text('Bạn có chắc muốn xóa đánh giá này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await FirebaseFirestore.instance
            .collection('reviews')
            .doc(reviewId)
            .delete();
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Đã xóa đánh giá'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _formatReviewTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return '${diff.inDays} ngày trước';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} giờ trước';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} phút trước';
    } else {
      return 'Vừa xong';
    }
  }

  Widget _buildVerificationSection(Map<String, dynamic> product) {
    final verificationCount = product['verificationCount'] ?? 0;
    final lastVerification = product['lastVerification'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF4CAF50).withOpacity(0.1),
            const Color(0xFF66BB6A).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.verified, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lượt xác thực',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$verificationCount lần',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
                if (lastVerification != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Gần nhất: ${_formatDate(lastVerification)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 80, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    
    DateTime? dateTime;
    if (date is Timestamp) {
      dateTime = date.toDate();
    } else if (date is String) {
      dateTime = DateTime.tryParse(date);
    } else if (date is DateTime) {
      dateTime = date;
    }
    
    if (dateTime == null) return 'N/A';
    
    return DateFormat('dd/MM/yyyy').format(dateTime);
  }
}

// Widget cho phần nhập đánh giá
class _ReviewInputSection extends StatefulWidget {
  final String productId;

  const _ReviewInputSection({required this.productId});

  @override
  State<_ReviewInputSection> createState() => _ReviewInputSectionState();
}

class _ReviewInputSectionState extends State<_ReviewInputSection> {
  int _selectedRating = 5;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập bình luận'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Lấy thông tin user thật từ Auth
      final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);
      final userId = authProvider.userModel?.uid;
      final userName = authProvider.userModel?.displayName ?? 'Người dùng';
      
      if (userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vui lòng đăng nhập để đánh giá'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
      
      // Lưu review vào Firestore
      await FirebaseFirestore.instance.collection('reviews').add({
        'productId': widget.productId,
        'rating': _selectedRating,
        'comment': _commentController.text.trim(),
        'userId': userId,
        'userName': userName,
        'createdAt': Timestamp.now(), // Dùng Timestamp.now() thay vì serverTimestamp()
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Đánh giá của bạn đã được gửi!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        _commentController.clear();
        setState(() => _selectedRating = 5);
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
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Đánh giá của bạn',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Để lại bình luận của bạn về sản phẩm',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          
          // Rating stars - Clickable
          Row(
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedRating = starIndex;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    starIndex <= _selectedRating ? Icons.star : Icons.star_border,
                    size: 28,
                    color: Colors.orange,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          
          // Comment input
          TextField(
            controller: _commentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Nhập bình luận của bạn...',
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.green, width: 2),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 12),
          
          // Submit button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Gửi đánh giá',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
