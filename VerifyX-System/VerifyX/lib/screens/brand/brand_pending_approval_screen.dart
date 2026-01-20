import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart' as custom_auth;
import '../auth/login_screen.dart';

class BrandPendingApprovalScreen extends StatelessWidget {
  final String status; // 'pending', 'rejected', 'suspended'
  final String? rejectionReason;

  const BrandPendingApprovalScreen({
    super.key,
    required this.status,
    this.rejectionReason,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    String title;
    String message;

    switch (status) {
      case 'rejected':
        icon = Icons.cancel;
        color = Colors.red;
        title = 'Tài khoản bị từ chối';
        message = 'Rất tiếc, tài khoản doanh nghiệp của bạn đã bị từ chối.\n\n'
            'Lý do: ${rejectionReason ?? "Không rõ"}\n\n'
            'Vui lòng liên hệ admin để biết thêm chi tiết hoặc đăng ký lại với thông tin chính xác.';
        break;
      case 'suspended':
        icon = Icons.block;
        color = Colors.grey[700]!;
        title = 'Tài khoản bị tạm khóa';
        message = 'Tài khoản doanh nghiệp của bạn đang bị tạm khóa.\n\n'
            'Bạn không thể đăng sản phẩm mới cho đến khi được kích hoạt lại.\n\n'
            'Vui lòng liên hệ admin để biết thêm thông tin.';
        break;
      default:
        icon = Icons.pending_actions;
        color = Colors.orange;
        title = 'Đang chờ xét duyệt';
        message = 'Tài khoản doanh nghiệp của bạn đang được xem xét bởi admin.\n\n'
            'Quá trình này có thể mất 1-3 ngày làm việc.\n\n'
            'Bạn sẽ nhận được thông báo qua email khi tài khoản được phê duyệt.';
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'VerifyX',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final authProvider = Provider.of<custom_auth.AuthProvider>(
                context,
                listen: false,
              );
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 60,
                    color: color,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue[700],
                        size: 24,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          status == 'rejected'
                              ? 'Liên hệ admin: admin@verifyx.com'
                              : 'Cần hỗ trợ? Liên hệ admin@verifyx.com',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.blue[900],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (status == 'pending') ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () {
                      // Refresh to check status
                      final authProvider = Provider.of<custom_auth.AuthProvider>(
                        context,
                        listen: false,
                      );
                      authProvider.refreshUserModel();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Kiểm tra trạng thái'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
