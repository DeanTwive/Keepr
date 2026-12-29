/// Web/non-IO stub for [JarPhotoStorage].
abstract final class JarPhotoStorage {
  static bool get isSupported => false;

  static Future<String?> pickAndPersistJarPhoto() async => null;

  static Future<String?> resolveExistingAbsolutePath(
    String? storedPath,
  ) async => null;

  static Future<void> deletePhoto(String? storedPath) async {}

  static Future<void> clearAll() async {}
}
