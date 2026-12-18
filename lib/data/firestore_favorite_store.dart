import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';

/// Latihan 3 implementasi FavoriteStore dengan Cloud Firestore
class FirestoreFavoriteStore implements FavoriteStore {
  FirestoreFavoriteStore(this.uid, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// uid user yang sedang login (dari Firebase Authentication).
  final String uid;
  final FirebaseFirestore _firestore;

  /// Koleksi favorit milik user ini saja.
  CollectionReference<Map<String, dynamic>> get _favorites =>
      _firestore.collection('users').doc(uid).collection('favorites');

  /// id resep dipakai sebagai id dokumen, sehingga satu resep = satu dokumen.
  DocumentReference<Map<String, dynamic>> _doc(int recipeId) =>
      _favorites.doc('$recipeId');

  // READ: semua favorit, yang terbaru disimpan di atas.
  @override
  Future<List<Favorite>> getAll() async {
    final snapshot =
        await _favorites.orderBy('savedAt', descending: true).get();
    return snapshot.docs.map((doc) => _fromData(doc.data())).toList();
  }

  // CREATE: set() menimpa dokumen dengan id yang sama, bukan error.
  @override
  Future<void> insert(Favorite favorite) {
    return _doc(favorite.recipe.id).set({
      'recipe': favorite.recipe.toJson(),
      'note': favorite.note,
      'cookedCount': favorite.cookedCount,
      'savedAt': Timestamp.fromDate(favorite.savedAt),
    });
  }

  // UPDATE: hanya field note.
  @override
  Future<void> updateNote(int id, String note) {
    return _doc(id).update({'note': note});
  }

  // DELETE: satu dokumen berdasarkan id resep.
  @override
  Future<void> delete(int id) => _doc(id).delete();

  // DELETE ALL: semua dokumen favorit milik user ini (satu batch).
  @override
  Future<void> deleteAll() async {
    final snapshot = await _favorites.get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // UPDATE: tambah 1 di server, aman walau dua HP menambah bersamaan.
  @override
  Future<void> incrementCooked(int id) {
    return _doc(id).update({'cookedCount': FieldValue.increment(1)});
  }

  /// Dokumen Firestore -> objek Favorite.
  Favorite _fromData(Map<String, dynamic> data) {
    return Favorite(
      recipe: Recipe.fromJson(
        Map<String, dynamic>.from(data['recipe'] as Map),
      ),
      note: data['note'] as String? ?? '',
      cookedCount: (data['cookedCount'] as num?)?.toInt() ?? 0,
      savedAt: (data['savedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
