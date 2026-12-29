import 'dart:io';
import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// On-device photo persistence helper for Keep Jars (Android/iOS/Desktop).
///
/// Copies picked gallery photos out of volatile OS temp/cache folders into
/// `<appDocumentsDir>/jar_photos/` and returns only the stable relative path
/// to persist in Drift SQLite.
abstract final class JarPhotoStorage {
  static const String _folderName = 'jar_photos';
  static final ImagePicker _picker = ImagePicker();
  static final Random _random = Random();

  static bool get isSupported => true;

  /// Opens the device gallery, copies the chosen image into app-private storage,
  /// and returns a relative path (e.g. `jar_photos/jar_1735400000_1234.jpg`).
  static Future<String?> pickAndPersistJarPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(docsDir.path, _folderName));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final rawExt = p.extension(picked.path).toLowerCase();
    final safeExt = switch (rawExt) {
      '.jpg' || '.jpeg' || '.png' || '.webp' => rawExt,
      _ => '.jpg',
    };
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final suffix = _random.nextInt(9000) + 1000;
    final fileName = 'jar_${stamp}_$suffix$safeExt';
    final destPath = p.join(photosDir.path, fileName);

    await File(picked.path).copy(destPath);
    return '$_folderName/$fileName';
  }

  /// Resolves a stored relative (or legacy absolute) path to an existing file path.
  /// Returns `null` if the file does not exist on disk.
  static Future<String?> resolveExistingAbsolutePath(String? storedPath) async {
    if (storedPath == null || storedPath.trim().isEmpty) return null;
    final trimmed = storedPath.trim();

    try {
      File candidate;
      if (p.isAbsolute(trimmed)) {
        candidate = File(trimmed);
      } else {
        final docsDir = await getApplicationDocumentsDirectory();
        candidate = File(p.join(docsDir.path, trimmed));
      }
      return await candidate.exists() ? candidate.path : null;
    } catch (_) {
      return null;
    }
  }

  /// Best-effort deletion of a previously saved Keep Jar photo file.
  static Future<void> deletePhoto(String? storedPath) async {
    if (storedPath == null || storedPath.trim().isEmpty) return;
    try {
      final abs = await resolveExistingAbsolutePath(storedPath);
      if (abs == null) return;
      final file = File(abs);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup failures if OS already removed the file.
    }
  }

  /// Deletes all locally persisted Keep Jar photos (used on full local reset).
  static Future<void> clearAll() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(docsDir.path, _folderName));
      if (await photosDir.exists()) {
        await photosDir.delete(recursive: true);
      }
    } catch (_) {
      // Ignore cleanup failures during reset.
    }
  }
}
