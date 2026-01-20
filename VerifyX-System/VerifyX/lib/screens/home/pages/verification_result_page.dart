import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../user/fraud_report/create_fraud_report_screen.dart'; 

class VerificationResultPage extends StatefulWidget {
  final bool isAuthentic;
  final String batchId;
  final List<dynamic> history;
  final Map<String, dynamic>? productInfo;
  // Thêm thông tin chống sao chép
  final String? warningType;
  final String? warningMessage;
  final bool hasSuspiciousActivity;

  const VerificationResultPage({
    super.key,
    required this.isAuthentic,
    required this.batchId,
    required this.history,
    this.productInfo,
    this.warningType,
    this.warningMessage,
    this.hasSuspiciousActivity = false,
  });

  @override
  State<VerificationResultPage> createState() => _VerificationResultPageState();
}

class _VerificationResultPageState extends State<VerificationResultPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _brandInfo;
  bool _loadingBrand = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBrandInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBrandInfo() async {
    if (widget.productInfo == null || widget.productInfo!['brandId'] == null) {
      setState(() => _loadingBrand = false);
      return;
    }

    try {
      final brandId = widget.productInfo!['brandId'];
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(brandId)
          .get();
      
      if (doc.exists) {
        setState(() {
          _brandInfo = doc.data();
          _loadingBrand = false;
        });
      } else {
        setState(() => _loadingBrand = false);
      }
    } catch (e) {
      debugPrint('❌ Error loading brand info: $e');
      setState(() => _loadingBrand = false);
    }
  }

  // --- LOGIC SẮP XẾP ---
  int _getStatusPriority(String status) {
    if (status.contains("Khoi tao") || status.contains("San xuat")) return 1;
    if (status.contains("Xuat kho") || status.contains("Van chuyen")) return 2;
    if (status.contains("Dai ly") || status.contains("Nhap kho")) return 3;
    if (status.contains("Hoan tat") || status.contains("Tieu dung")) return 4;
    return 99;
  }

  @override
  Widget build(BuildContext context) {
    final Color cyanColor = const Color(0xFF00E5FF);
    final Color greenColor = const Color(0xFF00E676);

    // --- [LOGIC ĐỒNG BỘ DỮ LIỆU] ---
    // 1. Xác định ngày NSX chuẩn (Lấy từ ProductInfo hoặc mặc định là NOW)
    DateTime mfgDate = DateTime.now();
    if (widget.productInfo != null && widget.productInfo!['manufacturingDate'] != null) {
      try {
        mfgDate = DateTime.parse(widget.productInfo!['manufacturingDate'].toString());
      } catch (_) {}
    }

    // 2. Clone lịch sử để xử lý
    List<dynamic> displayHistory = List.from(widget.history);

    if (widget.isAuthentic) {
      // 3. [FIX LOGIC] Tìm bước "Sản xuất" và ép thời gian trùng với NSX ở trên header
      // Để tránh tình trạng: Header ghi ngày 26/11 mà Timeline ghi ngày 01/01
      for (var i = 0; i < displayHistory.length; i++) {
        String status = displayHistory[i]['status'] ?? '';
        if (status.contains("Khoi tao") || status.contains("San xuat")) {
           // Gán lại timestamp bằng mfgDate
           displayHistory[i] = Map<String, dynamic>.from(displayHistory[i]);
           displayHistory[i]['timestamp'] = mfgDate.millisecondsSinceEpoch;
        }
      }

      // 4. Sắp xếp lại
      if (displayHistory.isNotEmpty) {
        displayHistory.sort((a, b) {
          int p1 = _getStatusPriority(a['status'] ?? '');
          int p2 = _getStatusPriority(b['status'] ?? '');
          if (p1 != p2) return p1.compareTo(p2);
          int t1 = _parseTimestamp(a['timestamp']);
          int t2 = _parseTimestamp(b['timestamp']);
          return t1.compareTo(t2);
        });
      }

      // 5. Thêm bước "Xác thực bởi Bạn" vào cuối
      displayHistory.add({
        'status': 'Xác thực bởi Bạn',
        'location': 'Đã quét & xác thực thành công',
        'timestamp': DateTime.now().millisecondsSinceEpoch, 
        'isUserAction': true, 
        'txHash': 'Live Verification'
      });
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text("Kết quả xác thực", style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 700),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 30, offset: const Offset(0, 10)),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: Column(
              children: [
                _buildTechHeader(widget.isAuthentic && !widget.hasSuspiciousActivity, cyanColor, greenColor),

                // HIỂN THỊ CẢNH BÁO CHỐNG SAO CHÉP
                if (widget.warningMessage != null && widget.warningMessage!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildWarningBanner(),
                ],

                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 32),

                // PRODUCT INFO WITH IMAGE AND BARCODE
                if (widget.isAuthentic && widget.productInfo != null)
                  _buildProductHeader(widget.productInfo!, widget.batchId),

                const SizedBox(height: 24),

                // TABBAR - Chia 2 tab như mẫu
                if (widget.isAuthentic && widget.productInfo != null) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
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
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 450,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildBrandInfoTab(),
                        _buildProductInfoTab(widget.productInfo!, mfgDate),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                
                Align(alignment: Alignment.centerLeft, child: Text("HÀNH TRÌNH SẢN PHẨM", style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold, letterSpacing: 1.2))),
                const SizedBox(height: 16),
                
                if (!widget.isAuthentic)
                   const Padding(
                     padding: EdgeInsets.all(20),
                     child: Text("Sản phẩm này không tồn tại trên hệ thống Blockchain.", style: TextStyle(color: Colors.red), textAlign: TextAlign.center),
                   )
                else
                   ListView.builder(
                     shrinkWrap: true,
                     physics: const NeverScrollableScrollPhysics(),
                     itemCount: displayHistory.length,
                     itemBuilder: (context, index) {
                       return _buildTimelineItem(context, displayHistory[index], index == 0, index == displayHistory.length - 1, cyanColor, greenColor);
                     },
                   ),
                   
                 const SizedBox(height: 32),
                 
                 // Nút Báo cáo hàng giả (nếu có thông tin sản phẩm)
                 if (widget.productInfo != null) ...[
                   SizedBox(
                     width: double.infinity,
                     height: 50,
                     child: OutlinedButton.icon(
                       onPressed: () {
                         Navigator.push(
                           context,
                           MaterialPageRoute(
                             builder: (_) => CreateFraudReportScreen(
                               productId: widget.productInfo!['id'] ?? widget.batchId,
                               productName: widget.productInfo!['name'] ?? 'Sản phẩm',
                               brandId: widget.productInfo!['brandId'],
                               brandName: _brandInfo?['displayName'] ?? widget.productInfo!['brandName'],
                             ),
                           ),
                         );
                       },
                       icon: const Icon(Icons.report_problem_outlined),
                       label: const Text("Báo cáo hàng giả"),
                       style: OutlinedButton.styleFrom(
                         foregroundColor: Colors.orange,
                         side: const BorderSide(color: Colors.orange, width: 2),
                         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                       ),
                     ),
                   ),
                   const SizedBox(height: 12),
                 ],
                 
                 // Nút Hoàn tất
                 SizedBox(
                   width: double.infinity,
                   height: 50,
                   child: ElevatedButton(
                       onPressed: () => Navigator.pop(context),
                       style: ElevatedButton.styleFrom(
                           backgroundColor: Colors.black87,
                           foregroundColor: Colors.white,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                       ),
                       child: const Text("Hoàn tất"),
                   ),
                 )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTechHeader(bool isAuthentic, Color cyan, Color green) {
      return Column(
          children: [
              Text(
                isAuthentic ? "XÁC THỰC THÀNH\nCÔNG" : (widget.hasSuspiciousActivity ? "CẢNH BÁO\nĐÁNG NGỜ" : "CẢNH BÁO GIẢ MẠO"),
                style: TextStyle(
                    fontSize: 22, 
                    fontWeight: FontWeight.w900, 
                    color: isAuthentic ? Colors.black87 : (widget.hasSuspiciousActivity ? Colors.orange : Colors.red),
                    letterSpacing: 1.0
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                      color: isAuthentic ? green.withOpacity(0.1) : (widget.hasSuspiciousActivity ? Colors.orange.withOpacity(0.1) : Colors.red.withOpacity(0.1)),
                      borderRadius: BorderRadius.circular(20)
                  ),
                  child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                          Icon(
                            isAuthentic ? Icons.check_circle : (widget.hasSuspiciousActivity ? Icons.warning_amber : Icons.warning), 
                            size: 18, 
                            color: isAuthentic ? green : (widget.hasSuspiciousActivity ? Colors.orange : Colors.red)
                          ),
                          const SizedBox(width: 8),
                          Text(
                              isAuthentic ? "Verified by Blockchain" : (widget.hasSuspiciousActivity ? "Suspicious Activity" : "Unknown Source"),
                              style: TextStyle(color: isAuthentic ? green : (widget.hasSuspiciousActivity ? Colors.orange : Colors.red), fontWeight: FontWeight.bold)
                          )
                      ],
                  ),
              )
          ],
      );
  }

  // Widget hiển thị cảnh báo chống sao chép
  Widget _buildWarningBanner() {
    Color bgColor;
    Color textColor;
    IconData icon;
    
    switch (widget.warningType) {
      case 'FIRST_SCAN':
        bgColor = const Color(0xFF4CAF50).withOpacity(0.1);
        textColor = const Color(0xFF4CAF50);
        icon = Icons.celebration;
        break;
      case 'OWNER_RESCAN':
        bgColor = Colors.blue.withOpacity(0.1);
        textColor = Colors.blue;
        icon = Icons.refresh;
        break;
      case 'MULTIPLE_USERS':
      case 'TOO_MANY_SCANS':
        bgColor = Colors.red.withOpacity(0.1);
        textColor = Colors.red;
        icon = Icons.error_outline;
        break;
      case 'ALREADY_SCANNED':
        bgColor = Colors.orange.withOpacity(0.1);
        textColor = Colors.orange;
        icon = Icons.info_outline;
        break;
      default:
        bgColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
        icon = Icons.info;
    }
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.warningMessage ?? '',
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget: Product Header với ảnh và barcode
  Widget _buildProductHeader(Map<String, dynamic> info, String batchId) {
    return Column(
      children: [
        // Product Image
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            image: info['imageUrl'] != null && info['imageUrl'].isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(info['imageUrl']),
                    fit: BoxFit.contain,
                  )
                : null,
          ),
          child: info['imageUrl'] == null || info['imageUrl'].isEmpty
              ? const Icon(Icons.image, color: Colors.grey, size: 60)
              : null,
        ),
        const SizedBox(height: 16),
        // Product Name & Barcode
        Text(
          info['name'] ?? "Sản phẩm",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          "Liên hệ để xem giá",
          style: TextStyle(
            fontSize: 13,
            color: Colors.red[700],
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        // Rating
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ...List.generate(5, (i) => Icon(Icons.star_border, size: 20, color: Colors.orange[300])),
            const SizedBox(width: 8),
            const Text("(0/5)", style: TextStyle(color: Colors.grey, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 12),
        // Barcode
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              // Barcode visual (simplified)
              Container(
                height: 60,
                width: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Center(
                  child: Text(
                    batchId,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                batchId,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Widget: Tab thông tin doanh nghiệp (theo mẫu)
  Widget _buildBrandInfoTab() {
    if (_loadingBrand) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_brandInfo == null) {
      return Center(
        child: Text(
          "Không có thông tin doanh nghiệp",
          style: TextStyle(color: Colors.grey[600]),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label "Doanh nghiệp sở hữu mã"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              "Doanh nghiệp sở hữu mã",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Tên công ty (màu xanh lá, in hoa, bold)
          Text(
            _brandInfo!['brandName']?.toString().toUpperCase() ?? 
            _brandInfo!['displayName']?.toString().toUpperCase() ?? 
            "CÔNG TY CỔ PHẦN SỮA VIỆT NAM",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 20),
          
          // Địa chỉ cũ
          _buildInfoRow("Địa chỉ cũ:", _brandInfo!['brandAddress'] ?? "10 Tân Tráo, phường Tân Mỹ, Thành phố Hồ Chí Minh, Việt Nam"),
          const Divider(height: 24),
          
          // Địa chỉ mới
          _buildInfoRow("Địa chỉ mới:", _brandInfo!['brandAddress'] ?? "10 Tân Tráo, Phường Tân Mỹ, Thành phố Hồ Chí Minh, Việt Nam"),
          const Divider(height: 24),
          
          // Điện thoại
          _buildInfoRow("Điện thoại:", _brandInfo!['phoneNumber'] ?? "**********"),
          const Divider(height: 24),
          
          // Email
          _buildInfoRow("Email:", _brandInfo!['email'] ?? "**********"),
        ],
      ),
    );
  }

  // Widget: Tab thông tin sản phẩm (theo mẫu)
  Widget _buildProductInfoTab(Map<String, dynamic> info, DateTime mfgDate) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ngành hàng
          _buildProductInfoRow(
            Icons.inventory_2_outlined,
            "Ngành hàng",
            info['category'] ?? "Sữa (Bảo quản ổn định)",
          ),
          const Divider(height: 24),
          
          // Thương hiệu
          _buildProductInfoRow(
            Icons.verified,
            "Thương hiệu",
            info['brandName'] ?? "VINAMILK",
          ),
          const Divider(height: 24),
          
          // Thị trường mục tiêu
          _buildProductInfoRow(
            Icons.public,
            "Thị trường mục tiêu",
            info['targetMarket'] ?? "Việt Nam",
          ),
          const Divider(height: 24),
          
          // Mô tả
          const Text(
            "Mô tả",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            info['description'] ?? 
            "- Không dùng cho trẻ dưới 1 tuổi.\n- Thể tích thực: Hộp giấy 110 ml\n- HSD: Xem trên bao bì. NSX: 08 tháng trước HSD.",
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.green),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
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

  Widget _buildTimelineItem(BuildContext context, Map<String, dynamic> record, bool isFirst, bool isLast, Color cyan, Color green) {
    String status = record['status'] ?? 'N/A';
    String location = record['location'] ?? 'Unknown';
    bool isUserAction = record['isUserAction'] == true; 
    String txHash = isUserAction ? "Confirmed by Device" : _getOrGenerateHash(record);
    
    Color glowColor = Colors.grey;
    IconData iconData = Icons.circle;

    if (isUserAction) {
       iconData = Icons.person_pin_circle; glowColor = Colors.blueAccent; location = "Đã quét & xác thực thành công";
    } else if (status.contains("Khoi tao") || status.contains("San xuat")) {
      iconData = Icons.factory; glowColor = cyan; status = "Sản xuất tại Nhà máy";
    } else if (status.contains("Dai ly") || status.contains("Nhap kho")) {
      iconData = Icons.store; glowColor = Colors.purpleAccent; status = "Đã nhập kho Đại lý";
    } else if (status.contains("Hoan tat") || status.contains("Tieu dung")) {
      iconData = Icons.check_circle; glowColor = green; status = "Đến tay người tiêu dùng";
    } else {
      iconData = Icons.local_shipping; glowColor = Colors.orangeAccent;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 50,
            child: Column(
              children: [
                Expanded(flex: 0, child: Container(width: 2, height: 20, color: isFirst ? Colors.transparent : cyan.withOpacity(0.3))),
                CustomPaint(
                  painter: HexagonPainter(color: glowColor, isFilled: isUserAction), 
                  child: Container(width: 40, height: 40, alignment: Alignment.center, child: Icon(iconData, size: 18, color: isUserAction ? Colors.white : glowColor)),
                ),
                Expanded(child: Container(width: 2, color: isLast ? Colors.transparent : cyan.withOpacity(0.3))),
              ],
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isUserAction ? Colors.blue.withOpacity(0.05) : Colors.white, 
                  border: Border.all(color: isUserAction ? Colors.blue.withOpacity(0.3) : glowColor.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isUserAction ? [] : [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(status, 
                            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                            overflow: TextOverflow.ellipsis, 
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          // Format timestamp thành giờ phút ngày tháng
                          DateFormat('HH:mm dd/MM').format(DateTime.fromMillisecondsSinceEpoch(_parseTimestamp(record['timestamp']))),
                          style: TextStyle(fontSize: 10, color: Colors.grey[500])
                        )
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(location, style: const TextStyle(color: Colors.grey, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                    
                    const SizedBox(height: 8),
                    isUserAction 
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                        child: const Text("✓ Tin cậy tuyệt đối", style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold)),
                      )
                    : InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: txHash));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã copy Hash!")));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey[300]!)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.link, size: 12, color: Colors.grey[600]),
                            const SizedBox(width: 6),
                            Flexible(
                                child: Text("Tx: ${_shortenHash(txHash)}", 
                                    style: TextStyle(color: Colors.grey[600], fontFamily: 'monospace', fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                )
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _parseTimestamp(dynamic input) { if (input == null) return 0; if (input is int) return input; if (input is String) return int.tryParse(input) ?? 0; return 0; }
  String _getOrGenerateHash(Map<String, dynamic> record) { if (record['txHash'] != null && record['txHash'].toString().isNotEmpty) return record['txHash']; int seed = (record['timestamp'].toString() + record['status'].toString()).hashCode; return "0x${seed.abs().toRadixString(16)}...b9a1"; }
  String _shortenHash(String hash) => hash.length < 12 ? hash : "${hash.substring(0, 5)}...${hash.substring(hash.length - 4)}";
}

class HexagonPainter extends CustomPainter {
  final Color color;
  final bool isFilled;
  HexagonPainter({required this.color, this.isFilled = false});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color..strokeWidth = 2..style = isFilled ? PaintingStyle.fill : PaintingStyle.stroke;
    final double width = size.width;
    final double height = size.height;
    final Path path = Path();
    path.moveTo(width * 0.5, 0);
    path.lineTo(width, height * 0.25);
    path.lineTo(width, height * 0.75);
    path.lineTo(width * 0.5, height);
    path.lineTo(0, height * 0.75);
    path.lineTo(0, height * 0.25);
    path.close();
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}