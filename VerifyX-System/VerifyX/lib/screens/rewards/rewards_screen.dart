import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Phần thưởng'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('verifications')
            .where('userId', isEqualTo: currentUser?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          // Tính điểm từ verifications
          final verifications = snapshot.data?.docs ?? [];
          int totalPoints = 0;
          for (var doc in verifications) {
            final data = doc.data() as Map<String, dynamic>;
            totalPoints += 10;
            if (data['isAuthentic'] == true) {
              totalPoints += 5;
            }
          }

          // Xác định hạng
          String rank;
          Color rankColor;
          if (totalPoints >= 500) {
            rank = 'Platinum';
            rankColor = const Color(0xFFE5E4E2);
          } else if (totalPoints >= 300) {
            rank = 'Gold';
            rankColor = const Color(0xFFFFD700);
          } else if (totalPoints >= 150) {
            rank = 'Silver';
            rankColor = const Color(0xFFC0C0C0);
          } else {
            rank = 'Bronze';
            rankColor = const Color(0xFFCD7F32);
          }

          // Tính % tiến độ đến hạng tiếp theo
          String nextRank;
          double progress;
          int pointsNeeded;
          
          if (totalPoints >= 500) {
            nextRank = 'Max';
            progress = 1.0;
            pointsNeeded = 0;
          } else if (totalPoints >= 300) {
            nextRank = 'Platinum';
            progress = (totalPoints - 300) / (500 - 300);
            pointsNeeded = 500 - totalPoints;
          } else if (totalPoints >= 150) {
            nextRank = 'Gold';
            progress = (totalPoints - 150) / (300 - 150);
            pointsNeeded = 300 - totalPoints;
          } else {
            nextRank = 'Silver';
            progress = totalPoints / 150;
            pointsNeeded = 150 - totalPoints;
          }

          final scanCount = verifications.length;
          final authenticCount = verifications.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['isAuthentic'] == true;
          }).length;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Header với gradient xanh lá
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF4CAF50),
                        Color(0xFF66BB6A),
                        Color(0xFF81C784),
                      ],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Rewards Card đẹp mắt
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withOpacity(0.95),
                              Colors.white.withOpacity(0.85),
                            ],
                          ),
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
                          children: [
                            // Header: Current Rank
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: rankColor.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.emoji_events,
                                        color: rankColor,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Hạng hiện tại',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                        Text(
                                          rank,
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: rankColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                // Total Points
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.stars,
                                        color: Color(0xFF4CAF50),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '$totalPoints',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF4CAF50),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        'điểm',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 20),
                            
                            // Progress bar
                            if (totalPoints < 500) ...[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Tiến độ đến $nextRank',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        'Còn $pointsNeeded điểm',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange[700],
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 8,
                                      backgroundColor: Colors.grey[200],
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        rankColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${(progress * 100).toStringAsFixed(0)}% hoàn thành',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.amber[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.amber[200]!,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.workspace_premium,
                                      color: Colors.amber[700],
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Text(
                                        'Chúc mừng! Bạn đã đạt hạng cao nhất',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            
                            // Stats Row
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildMiniStat(
                                    icon: Icons.qr_code_scanner,
                                    value: scanCount.toString(),
                                    label: 'Đã quét',
                                    color: const Color(0xFF4CAF50),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 40,
                                    color: Colors.grey[300],
                                  ),
                                  _buildMiniStat(
                                    icon: Icons.verified,
                                    value: authenticCount.toString(),
                                    label: 'Chính hãng',
                                    color: Colors.blue[600]!,
                                  ),
                                  Container(
                                    width: 1,
                                    height: 40,
                                    color: Colors.grey[300],
                                  ),
                                  _buildMiniStat(
                                    icon: Icons.card_giftcard,
                                    value: '${(totalPoints / 50).floor()}',
                                    label: 'Voucher',
                                    color: Colors.orange[600]!,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Danh sách voucher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Đổi quà tặng',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildRewardCard(
                        context,
                        title: 'Voucher 50.000đ',
                        points: 50,
                        icon: Icons.local_offer,
                        color: const Color(0xFF2196F3),
                        canRedeem: totalPoints >= 50,
                        currentPoints: totalPoints,
                      ),
                      _buildRewardCard(
                        context,
                        title: 'Voucher 100.000đ',
                        points: 100,
                        icon: Icons.card_giftcard,
                        color: const Color(0xFF9C27B0),
                        canRedeem: totalPoints >= 100,
                        currentPoints: totalPoints,
                      ),
                      _buildRewardCard(
                        context,
                        title: 'Voucher 200.000đ',
                        points: 200,
                        icon: Icons.redeem,
                        color: const Color(0xFFFF9800),
                        canRedeem: totalPoints >= 200,
                        currentPoints: totalPoints,
                      ),
                      _buildRewardCard(
                        context,
                        title: 'Voucher 500.000đ',
                        points: 350,
                        icon: Icons.stars,
                        color: const Color(0xFFE91E63),
                        canRedeem: totalPoints >= 350,
                        currentPoints: totalPoints,
                      ),
                      _buildRewardCard(
                        context,
                        title: 'Voucher 1.000.000đ',
                        points: 600,
                        icon: Icons.workspace_premium,
                        color: const Color(0xFFFFD700),
                        canRedeem: totalPoints >= 600,
                        currentPoints: totalPoints,
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRewardCard(
    BuildContext context, {
    required String title,
    required int points,
    required IconData icon,
    required Color color,
    required bool canRedeem,
    required int currentPoints,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canRedeem ? color.withOpacity(0.3) : Colors.grey[200]!,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: canRedeem ? color.withOpacity(0.1) : Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(canRedeem ? 0.15 : 0.05),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: canRedeem ? color : Colors.grey[400],
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: canRedeem ? Colors.black87 : Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.stars,
                      size: 16,
                      color: canRedeem ? color : Colors.grey[400],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$points điểm',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: canRedeem ? color : Colors.grey[500],
                      ),
                    ),
                  ],
                ),
                if (!canRedeem) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Còn thiếu ${points - currentPoints} điểm',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red[400],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Button
          ElevatedButton(
            onPressed: canRedeem
                ? () {
                    _showRedeemDialog(context, title, points);
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: canRedeem ? const Color(0xFF4CAF50) : Colors.grey[300],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: canRedeem ? 2 : 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              minimumSize: const Size(80, 40),
            ),
            child: Text(
              canRedeem ? 'Đổi' : 'Chưa đủ',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRedeemDialog(BuildContext context, String title, int points) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.check_circle,
                color: Color(0xFF4CAF50),
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Xác nhận đổi quà'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bạn muốn đổi:'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Giá: $points điểm',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Hủy',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white),
                      const SizedBox(width: 12),
                      Text('Đã đổi $title thành công!'),
                    ],
                  ),
                  backgroundColor: const Color(0xFF4CAF50),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 28,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }
}
