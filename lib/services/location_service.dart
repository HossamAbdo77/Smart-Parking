import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/location_model.dart';

class LocationService {
  LocationService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _locations =>
      _firestore.collection('locations');

  Stream<List<LocationModel>> streamLocations() {
    return _locations.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snap,
    ) {
      final List<LocationModel> list =
          snap.docs.map(LocationModel.fromDoc).toList();
      list.sort((LocationModel a, LocationModel b) => a.name.compareTo(b.name));
      return list;
    });
  }

  Future<List<LocationModel>> fetchLocationsByType(String type) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _locations.where('type', isEqualTo: type).get();
    return snap.docs.map(LocationModel.fromDoc).toList();
  }

  Future<void> saveLocation({
    String? id,
    required String name,
    required String type,
    required int employeeSlots,
    int studentSlots = 0,
    required int visitorSlots,
  }) async {
    final Map<String, dynamic> payload = <String, dynamic>{
      'name': name,
      'type': type,
      'employeeSlots': employeeSlots,
      'studentSlots': studentSlots,
      'visitorSlots': visitorSlots,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    if (id == null || id.isEmpty) {
      payload['createdAt'] = DateTime.now().toIso8601String();
      await _locations.add(payload);
      return;
    }

    await _locations.doc(id).set(payload, SetOptions(merge: true));
  }

  Future<void> deleteLocation(String id) {
    return _locations.doc(id).delete();
  }
}
