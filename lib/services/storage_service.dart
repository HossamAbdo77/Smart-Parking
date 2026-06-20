import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  StorageService(this._storage);

  final FirebaseStorage _storage;

  Reference get _avatars => _storage.ref().child('avatars');
  Reference get _idCards => _storage.ref().child('id-cards');

  Future<XFile?> pickImage({int maxSize = 512}) async {
    final picker = ImagePicker();
    return picker.pickImage(source: ImageSource.gallery, maxWidth: maxSize.toDouble(), maxHeight: maxSize.toDouble());
  }

  Future<XFile?> pickIdCardImage() async {
    final picker = ImagePicker();
    return picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
  }

  Future<String?> uploadAvatar({
    required String uid,
    required XFile image,
  }) async {
    final file = File(image.path);
    final ref = _avatars.child('$uid.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  Future<String?> uploadIdCard({
    required String uid,
    required XFile image,
  }) async {
    final file = File(image.path);
    final ref = _idCards.child('$uid.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  Future<void> deleteAvatar(String uid) async {
    try {
      await _avatars.child('$uid.jpg').delete();
    } on FirebaseException catch (_) {}
  }

  Future<void> deleteIdCard(String uid) async {
    try {
      await _idCards.child('$uid.jpg').delete();
    } on FirebaseException catch (_) {}
  }
}
