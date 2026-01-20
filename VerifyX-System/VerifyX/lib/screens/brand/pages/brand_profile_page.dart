import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Để dùng Clipboard
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import 'brand_info_edit_page.dart';

class BrandProfilePage extends StatefulWidget {
  const BrandProfilePage({super.key});

  @override
  State<BrandProfilePage> createState() => _BrandProfilePageState();
}

class _BrandProfilePageState extends State<BrandProfilePage> {
  // Controller form
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _taxController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load dữ liệu user vào form
    final user = context.read<AuthProvider>().userModel;
    if (user != null) {
      _emailController.text = user.email;
      _phoneController.text = user.phoneNumber ?? "";
      // Các trường khác nếu chưa có trong model thì để trống hoặc giả lập
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final width = MediaQuery.of(context).size.width;
    bool isDesktop = width > 900;

    return Container(
      color: AppColors.adminBackground,
      padding: const EdgeInsets.all(24),
      child: isDesktop 
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 1, child: _buildLeftColumn(user)),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: _buildRightColumn()),
            ],
          )
        : SingleChildScrollView(
            child: Column(
              children: [
                _buildLeftColumn(user),
                const SizedBox(height: 24),
                _buildRightColumn(),
              ],
            ),
          ),
    );
  }

  // CỘT TRÁI: Logo & Blockchain Info
  Widget _buildLeftColumn(dynamic user) {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
          const CircleAvatar(
            radius: 50,
            backgroundColor: AppColors.kpiBlue,
            child: Icon(Icons.business, size: 50, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(
            user?.brandName ?? user?.displayName ?? "Tên Doanh Nghiệp",
            style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(20)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 16, color: Colors.blue),
                SizedBox(width: 4),
                Text("Verified Brand", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Giới thiệu
          Text(
            "Giới thiệu",
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(
            user?.brandDescription ?? "công ty chuyên về mỹ phẩm",
            style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          
          const Divider(height: 32),
          
          // Thông tin chi tiết
          _buildInfoRow(Icons.email, "Email Liên hệ", user?.email ?? "N/A"),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.phone, "Số điện thoại", user?.phoneNumber ?? "0123459999"),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.receipt_long, "Mã số thuế", user?.taxCode ?? "N/A"),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.language, "Website", "VD: https://example.com"),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.business, "Mô tả về Brand", user?.brandDescription ?? "công ty chuyên về mỹ phẩm"),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.location_city, "Địa chỉ", "hiệp bình chánh, thủ đức, tp hồ chí minh"),
          
          const Divider(height: 32),
          
          // Nút chỉnh sửa thông tin Brand
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BrandInfoEditPage(),
                  ),
                );
              },
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Chỉnh sửa thông tin Brand'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Ví Blockchain
          Align(alignment: Alignment.centerLeft, child: Text("Ví Blockchain:", style: GoogleFonts.inter(color: Colors.grey))),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "0x71C...b9a", // Thay bằng user.walletAddress thật
                    style: GoogleFonts.robotoMono(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(const ClipboardData(text: "0x71C7656EC7ab88b098defB751B7401B5f6d89b9a"));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã sao chép địa chỉ ví")));
                  },
                  child: const Icon(Icons.copy, size: 18, color: Colors.grey),
                )
              ],
            ),
          )
        ],
        ),
      ),
    );
  }

  // CỘT PHẢI: Form thông tin
  Widget _buildRightColumn() {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Text("Thông tin chi tiết", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          
          _buildInputGroup("Email Liên hệ", _emailController, Icons.email),
          _buildInputGroup("Số điện thoại", _phoneController, Icons.phone),
          Row(
            children: [
              Expanded(child: _buildInputGroup("Mã số thuế", _taxController, Icons.assignment)),
              const SizedBox(width: 16),
              Expanded(child: _buildInputGroup("Website", TextEditingController(text: "https://verifyx.com"), Icons.language)),
            ],
          ),
          _buildInputGroup("Địa chỉ Trụ sở", _addressController, Icons.location_city),
          
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.kpiBlue),
              child: const Text("Lưu thay đổi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          )
        ],
        ),
      ),
    );
  }

  Widget _buildInputGroup(String label, TextEditingController controller, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 20, color: Colors.grey),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}