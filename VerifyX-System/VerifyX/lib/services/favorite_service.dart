import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Thêm sản phẩm vào danh sách yêu thích
  Future<void> addFavorite(String userId, String productId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .set({
        'productId': productId,
        'addedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Lỗi khi thêm sản phẩm yêu thích: $e');
    }
  }

  // Xóa sản phẩm khỏi danh sách yêu thích
  Future<void> removeFavorite(String userId, String productId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .delete();
    } catch (e) {
      throw Exception('Lỗi khi xóa sản phẩm yêu thích: $e');
    }
  }

  // Kiểm tra sản phẩm có trong danh sách yêu thích không
  Future<bool> isFavorite(String userId, String productId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Lấy stream danh sách sản phẩm yêu thích
  Stream<List<String>> getFavoriteProductIds(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  // Lấy danh sách sản phẩm yêu thích với thông tin chi tiết
  Stream<List<Map<String, dynamic>>> getFavoriteProducts(String userId) {
    return getFavoriteProductIds(userId).asyncMap((productIds) async {
      if (productIds.isEmpty) return [];
      
      final products = await Future.wait(
        productIds.map((id) => 
          _firestore.collection('products').doc(id).get()
        ),
      );
      
      return products
          .where((doc) => doc.exists)
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList();
    });
  }
}
