import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AppUser> createUserIfMissing(User firebaseUser) async {
    final docRef = _db.collection('users').doc(firebaseUser.uid);
    final snap = await docRef.get();

    if (!snap.exists) {
      await docRef.set({
        'uid': firebaseUser.uid,
        'phone': firebaseUser.phoneNumber ?? 'demo-customer',
        'name': 'Demo Customer',
        'role': 'customer',
        'address': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    final newSnap = await docRef.get();
    final data = newSnap.data() ?? {};

    return AppUser(
      uid: firebaseUser.uid,
      phone: data['phone'] ?? firebaseUser.phoneNumber ?? 'demo-customer',
      name: data['name'] ?? 'Demo Customer',
      role: data['role'] ?? 'customer',
      address: data['address'] ?? '',
    );
  }

  Future<void> updateProfile({
    required String uid,
    required String name,
    required String address,
  }) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'address': address,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> createTankerVisit({
    required String firmName,
    required String tankerNumber,
    required String quantity,
    required String location,
    required double inLat,
    required double inLng,
    required String createdBy,
  }) async {
    final docRef = await _db.collection('tanker_visits').add({
      'firmName': firmName,
      'tankerNumber': tankerNumber,
      'quantity': quantity,
      'location': location,
      'inPhotoUrl': '',
      'inTime': FieldValue.serverTimestamp(),
      'inLat': inLat,
      'inLng': inLng,
      'outPhotoUrl': '',
      'outTime': null,
      'outLat': null,
      'outLng': null,
      'status': 'in',
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  Future<void> updateInPhoto(String visitId, String photoUrl) async {
    await _db.collection('tanker_visits').doc(visitId).set({
      'inPhotoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTankerVisits([String? userId]) {
    Query<Map<String, dynamic>> query = _db.collection('tanker_visits');

    if (userId != null && userId.isNotEmpty) {
      query = query.where('createdBy', isEqualTo: userId);
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getPendingTankerVisits([
    String? userId,
  ]) {
    Query<Map<String, dynamic>> query = _db
        .collection('tanker_visits')
        .where('status', isEqualTo: 'in');

    if (userId != null && userId.isNotEmpty) {
      query = query.where('createdBy', isEqualTo: userId);
    }

    return query.snapshots();
  }

  Future<void> completeTankerVisit({
    required String visitId,
    required double outLat,
    required double outLng,
    String outPhotoUrl = '',
  }) async {
    await _db.collection('tanker_visits').doc(visitId).set({
      'outPhotoUrl': outPhotoUrl,
      'outTime': FieldValue.serverTimestamp(),
      'outLat': outLat,
      'outLng': outLng,
      'status': 'completed',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateOutPhoto(String visitId, String photoUrl) async {
    await _db.collection('tanker_visits').doc(visitId).set({
      'outPhotoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}