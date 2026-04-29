import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Firebase Storage Service
/// Handles uploading, deleting, and retrieving face reference images.
/// ═══════════════════════════════════════════════════════════════════════

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Base path for face images in Firebase Storage
  static const String _faceImagesPath = 'face_images';

  // ─── Upload Face Image ────────────────────────────────────

  /// Upload a face reference image for a user.
  ///
  /// Saves to: `face_images/{uid}/reference_{index}.jpg`
  /// Returns the download URL of the uploaded image.
  Future<String> uploadFaceImage(
    String uid,
    Uint8List imageBytes,
    int index,
  ) async {
    try {
      final String path = '$_faceImagesPath/$uid/reference_$index.jpg';
      final Reference ref = _storage.ref().child(path);

      // Upload with metadata
      final UploadTask task = ref.putData(
        imageBytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {
            'uid': uid,
            'index': index.toString(),
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      // Wait for upload to complete
      final TaskSnapshot snapshot = await task;

      // Get download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      debugPrint(
        'StorageService: Face image uploaded - $path',
      );
      return downloadUrl;
    } catch (e) {
      debugPrint('StorageService: Upload face image error - $e');
      rethrow;
    }
  }

  // ─── Delete Face Image ────────────────────────────────────

  /// Delete a specific face image from Storage by its URL.
  Future<void> deleteFaceImage(String uid, String imageUrl) async {
    try {
      final Reference ref = _storage.refFromURL(imageUrl);
      await ref.delete();

      debugPrint(
        'StorageService: Face image deleted for user $uid',
      );
    } catch (e) {
      debugPrint('StorageService: Delete face image error - $e');
      // Don't rethrow — image may already be deleted
    }
  }

  // ─── Delete All Face Images ───────────────────────────────

  /// Delete all face images for a user.
  Future<void> deleteAllFaceImages(String uid) async {
    try {
      final String path = '$_faceImagesPath/$uid';
      final Reference dirRef = _storage.ref().child(path);
      final ListResult result = await dirRef.listAll();

      // Delete each file
      for (final Reference fileRef in result.items) {
        await fileRef.delete();
      }

      debugPrint(
        'StorageService: All face images deleted for user $uid '
        '(${result.items.length} files)',
      );
    } catch (e) {
      debugPrint('StorageService: Delete all face images error - $e');
      // Don't rethrow — directory may not exist
    }
  }

  // ─── Get Face Image URLs ──────────────────────────────────

  /// Get all face image download URLs for a user.
  Future<List<String>> getFaceImageUrls(String uid) async {
    try {
      final String path = '$_faceImagesPath/$uid';
      final Reference dirRef = _storage.ref().child(path);
      final ListResult result = await dirRef.listAll();

      final List<String> urls = [];
      for (final Reference fileRef in result.items) {
        final String url = await fileRef.getDownloadURL();
        urls.add(url);
      }

      debugPrint(
        'StorageService: Retrieved ${urls.length} face image URLs for $uid',
      );
      return urls;
    } catch (e) {
      debugPrint('StorageService: Get face image URLs error - $e');
      return [];
    }
  }
}
