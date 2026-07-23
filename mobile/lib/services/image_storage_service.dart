import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'api_service.dart';

/// Persists every downloaded detection image to on-device storage under
/// `ApplicationDocumentsDirectory/MonkeyDetection/`.
///
/// This is the client-side half of the "always shows the newest image" bug
/// fix: every file is saved under a name derived from the unique detection
/// id (never a fixed/reused filename like `latest.jpg`), so a new detection
/// can never be shadowed by an old cached file, and history can keep every
/// past image around indefinitely.
class ImageStorageService {
  ImageStorageService._();
  static final ImageStorageService instance = ImageStorageService._();

  Directory? _detectionsDir;

  Future<Directory> _dir() async {
    if (_detectionsDir != null) return _detectionsDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'MonkeyDetection'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _detectionsDir = dir;
    return dir;
  }

  /// Downloads [imageUrl] and saves it as `<detectionId>.jpg`. Never
  /// overwrites a different detection's file; if this exact detection was
  /// already downloaded (e.g. after an app restart) the existing file is
  /// reused instead of re-downloading.
  Future<String> downloadAndSave({required String detectionId, required String imageUrl}) async {
    final dir = await _dir();
    final extension = p.extension(Uri.parse(imageUrl).path).isNotEmpty ? p.extension(Uri.parse(imageUrl).path) : '.jpg';
    final file = File(p.join(dir.path, '$detectionId$extension'));

    if (await file.exists() && await file.length() > 0) {
      return file.path;
    }

    final bytes = await ApiService.instance.downloadBytes(imageUrl);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<bool> exists(String localPath) => File(localPath).exists();

  Future<void> deleteAll() async {
    final dir = await _dir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    _detectionsDir = null;
  }

  Future<void> deleteFile(String localPath) async {
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
