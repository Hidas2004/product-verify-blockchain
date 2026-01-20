import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Trung tâm trợ giúp'),
        backgroundColor: const Color(0xFFFF5722),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFAQItem(
            'Làm thế nào để quét mã QR?',
            'Nhấn vào nút "Quét mã" trên trang chủ, sau đó đưa camera vào mã QR trên sản phẩm. Hệ thống sẽ tự động quét và hiển thị kết quả.',
          ),
          _buildFAQItem(
            'Sản phẩm không quét được?',
            'Đảm bảo mã QR không bị mờ hoặc hư hỏng. Thử điều chỉnh khoảng cách và ánh sáng. Bạn cũng có thể nhập mã thủ công.',
          ),
          _buildFAQItem(
            'Điểm tích lũy dùng để làm gì?',
            'Điểm tích lũy có thể đổi lấy voucher giảm giá. Mỗi lần quét thành công bạn sẽ nhận được điểm.',
          ),
          _buildFAQItem(
            'Làm sao biết sản phẩm chính hãng?',
            'Sau khi quét, hệ thống sẽ hiển thị trạng thái "Chính hãng" với biểu tượng màu xanh nếu sản phẩm được xác thực.',
          ),
          _buildFAQItem(
            'Liên hệ hỗ trợ',
            'Email: support@verifyx.com\nHotline: 1900 xxxx',
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                answer,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
