import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/banner_model.dart';

class BannerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'banners';

  // Get all active banners (for HomePage)
  Stream<List<BannerModel>> getActiveBanners() {
    return _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BannerModel.fromFirestore(doc))
            .toList());
  }

  // Get all banners (for Admin)
  Stream<List<BannerModel>> getAllBanners() {
    return _firestore
        .collection(_collection)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BannerModel.fromFirestore(doc))
            .toList());
  }

  // Add new banner
  Future<void> addBanner(BannerModel banner) async {
    await _firestore.collection(_collection).add(banner.toFirestore());
  }

  // Update banner
  Future<void> updateBanner(String id, BannerModel banner) async {
    await _firestore
        .collection(_collection)
        .doc(id)
        .update(banner.copyWith(updatedAt: DateTime.now()).toFirestore());
  }

  // Delete banner
  Future<void> deleteBanner(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }

  // Toggle banner active status
  Future<void> toggleBannerStatus(String id, bool isActive) async {
    await _firestore.collection(_collection).doc(id).update({
      'isActive': isActive,
      'updatedAt': Timestamp.now(),
    });
  }

  // Reorder banners
  Future<void> reorderBanners(List<BannerModel> banners) async {
    final batch = _firestore.batch();
    
    for (int i = 0; i < banners.length; i++) {
      final docRef = _firestore.collection(_collection).doc(banners[i].id);
      batch.update(docRef, {
        'order': i,
        'updatedAt': Timestamp.now(),
      });
    }
    
    await batch.commit();
  }
}
