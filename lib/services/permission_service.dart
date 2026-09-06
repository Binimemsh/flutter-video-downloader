import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

/// Centralizes permission checks so every screen fails the same,
/// predictable way instead of crashing with a platform exception.
///
/// NOTE: [DownloadService] writes downloads/imports to this app's own
/// external/app-documents folder, which needs no runtime permission on
/// either platform, and saving a copy to the system Gallery is handled
/// entirely by `gal`'s own permission flow. So this service is no longer
/// used to gate any part of downloading — it exists purely so
/// SettingsScreen can show the user their current media-permission status
/// (relevant mainly on iOS, where `photosAddOnly` maps to the "Add Photos
/// Only" permission `gal` relies on for gallery exports).
class PermissionService {
  /// Requests the platform's media-library permission. Handles the
  /// Android 13+ split into granular photos/videos/audio permissions vs.
  /// the older single "storage" permission on Android 12 and below.
  Future<bool> ensureStoragePermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      // Desktop/web write to app-local folders — no runtime permission needed.
      return true;
    }
    try {
      if (Platform.isIOS) {
        final status = await Permission.photosAddOnly.request();
        return status.isGranted || status.isLimited;
      }
      // Android: try the modern granular permission first, fall back to
      // legacy storage for OS versions where it isn't recognized.
      final videos = await Permission.videos.request();
      if (videos.isGranted) return true;
      final storage = await Permission.storage.request();
      return storage.isGranted;
    } catch (e) {
      // Never let a permission-plugin hiccup crash the caller — treat it as
      // "not granted" and let the UI show a clear message instead.
      return false;
    }
  }

  Future<bool> isStoragePermissionGranted() async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;
    try {
      if (Platform.isIOS) {
        final status = await Permission.photosAddOnly.status;
        return status.isGranted || status.isLimited;
      }
      final videos = await Permission.videos.status;
      if (videos.isGranted) return true;
      final storage = await Permission.storage.status;
      return storage.isGranted;
    } catch (e) {
      return false;
    }
  }

  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (_) {
      // Nothing more we can do if the OS refuses to open its own settings page.
    }
  }
}
