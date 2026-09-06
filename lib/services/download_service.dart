import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;
import 'package:gal/gal.dart';
import 'permission_service.dart';

/// A friendly, already-translated error — screens can show `.message`
/// (or just `toString()`) directly without further parsing.
class AppException implements Exception {
  final String message;
  AppException(this.message);
  @override
  String toString() => message;
}

typedef ProgressCallback = void Function(double progress);

class PlaylistVideoInfo {
  final String id;
  final String title;
  final Duration? duration;
  PlaylistVideoInfo({required this.id, required this.title, this.duration});
}

class VideoSearchInfo {
  final String id;
  final String title;
  final String author;
  final Duration? duration;
  final String? thumbnailUrl;
  VideoSearchInfo({
    required this.id,
    required this.title,
    required this.author,
    this.duration,
    this.thumbnailUrl,
  });
}

/// A file already saved by this app, for the in-app library/player.
class DownloadedFile {
  final String path;
  final String name;
  final int sizeBytes;
  final DateTime modified;
  final bool isAudio;

  DownloadedFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modified,
    required this.isAudio,
  });

  String get sizeLabel {
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Handles saving downloaded videos to disk, plus previewing, searching,
/// and cache management. Every public method here either succeeds or throws
/// an [AppException] with a message that's already safe to show the user.
class DownloadService {
  final yt.YoutubeExplode _yt = yt.YoutubeExplode();
  final PermissionService _permissions = PermissionService();

  static const _audioExtensions = ['.mp3', '.m4a', '.aac', '.wav', '.ogg'];

  bool isPlaylistUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('list=') || u.contains('/playlist');
  }

  /// Retries a transient-failure-prone operation with a short linear
  /// backoff, so a dropped wifi packet doesn't immediately surface as a
  /// hard error. This is the app's core recovery mechanism for network calls.
  Future<T> _withRetry<T>(Future<T> Function() action, {int attempts = 3}) async {
    Object? lastError;
    for (var i = 0; i < attempts; i++) {
      try {
        return await action();
      } on AppException {
        rethrow; // Already a clean, user-facing error — don't mask it by retrying blindly.
      } catch (e) {
        lastError = e;
        if (i < attempts - 1) {
          await Future.delayed(Duration(seconds: 1 + i));
        }
      }
    }
    throw AppException(_friendlyNetworkError(lastError));
  }

  String _friendlyNetworkError(Object? e) {
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('Failed host lookup')) {
      return 'የኢንተርኔት ግንኙነት የለም (No internet connection) — እባክዎ ያረጋግጡ እና እንደገና ይሞክሩ';
    }
    if (s.contains('TimeoutException') || s.contains('timed out')) {
      return 'ጊዜው አልቋል (Request timed out) — እባክዎ እንደገና ይሞክሩ';
    }
    return 'ችግር ተፈጥሯል (Something went wrong): ${s.replaceAll('Exception: ', '')}';
  }

  /// Lists every file this app has saved, newest first.
  Future<List<DownloadedFile>> listDownloadedFiles() async {
    try {
      final savePath = await getSavePath();
      final dir = Directory(savePath);
      if (!await dir.exists()) return [];

      final entries = await dir.list().toList();
      final files = <DownloadedFile>[];

      for (final entry in entries) {
        try {
          if (entry is! File) continue;
          final path = entry.path;
          final dot = path.lastIndexOf('.');
          if (dot < 0) continue;
          final ext = path.toLowerCase().substring(dot);
          final isMedia = ext == '.mp4' ||
              ext == '.webm' ||
              ext == '.mov' ||
              ext == '.mkv' ||
              _audioExtensions.contains(ext);
          if (!isMedia) continue;

          final stat = await entry.stat();
          files.add(DownloadedFile(
            path: path,
            name: path.split('/').last,
            sizeBytes: stat.size,
            modified: stat.modified,
            isAudio: _audioExtensions.contains(ext),
          ));
        } catch (_) {
          // Skip a single unreadable/corrupt entry rather than failing the whole list.
          continue;
        }
      }

      files.sort((a, b) => b.modified.compareTo(a.modified));
      return files;
    } catch (e) {
      throw AppException('ፋይሎችን ማንበብ አልተቻለም (Could not read downloaded files): $e');
    }
  }

  Future<String> renameFile(String oldPath, String newName) async {
    try {
      final oldFile = File(oldPath);
      if (!await oldFile.exists()) {
        throw AppException('ፋይሉ አልተገኘም (File not found)');
      }

      final dir = oldFile.parent.path;
      final ext = oldPath.substring(oldPath.lastIndexOf('.'));
      var safeName = newName.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      if (safeName.isEmpty) {
        throw AppException('ስም ባዶ መሆን የለበትም (Name cannot be empty)');
      }
      if (!safeName.toLowerCase().endsWith(ext.toLowerCase())) {
        safeName = '$safeName$ext';
      }

      final newPath = '$dir/$safeName';
      if (newPath == oldPath) return oldPath;
      if (await File(newPath).exists()) {
        throw AppException('ይህ ስም ቀድሞውኑ ጥቅም ላይ ውሏል (A file with this name already exists)');
      }

      final renamed = await oldFile.rename(newPath);
      return renamed.path;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('ስም መቀየር አልተቻለም (Could not rename file): $e');
    }
  }

  Future<void> deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw AppException('ፋይል ማጥፋት አልተቻለም (Could not delete file): $e');
    }
  }

  Future<String> importLocalFile(String sourcePath) async {
    try {
      final granted = await _permissions.ensureStoragePermission();
      if (!granted) {
        throw AppException('የፋይል መዳረሻ ፈቃድ ያስፈልጋል (Storage permission is required)');
      }

      final source = File(sourcePath);
      if (!await source.exists()) {
        throw AppException('ምንጭ ፋይል አልተገኘም (Source file not found)');
      }

      final savePath = await getSavePath();
      final originalName = sourcePath.split('/').last;
      var destPath = '$savePath/$originalName';

      if (await File(destPath).exists()) {
        final dotIndex = originalName.lastIndexOf('.');
        final base = dotIndex > 0 ? originalName.substring(0, dotIndex) : originalName;
        final ext = dotIndex > 0 ? originalName.substring(dotIndex) : '';
        final ts = DateTime.now().millisecondsSinceEpoch;
        destPath = '$savePath/${base}_$ts$ext';
      }

      await source.copy(destPath);
      return destPath;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('ማስገባት አልተሳካም (Import failed): $e');
    }
  }

  String? _extractPlaylistId(String url) {
    final match = RegExp(r'[?&]list=([a-zA-Z0-9_-]+)').firstMatch(url);
    return match?.group(1);
  }

  Future<List<PlaylistVideoInfo>> getPlaylistVideos(String url) async {
    final listId = _extractPlaylistId(url) ?? url.trim();

    if (listId == 'WL' || listId == 'LL') {
      throw AppException(
        'የግል ዝርዝሮች (Watch Later ወይም Liked videos) በዚህ መንገድ ማውረድ አይቻልም\n'
        '(Private lists like Watch Later or Liked Videos can\'t be accessed this way)',
      );
    }

    return _withRetry(() async {
      try {
        final playlist = await _yt.playlists.get(listId);
        final videos = await _yt.playlists.getVideos(playlist.id).toList();
        if (videos.isEmpty) {
          throw AppException(
            'ይህ ፕሌይሊስት ምንም ቪዲዮ አላገኘንም (Got zero videos back for this playlist).\n'
            'ወይ በእርግጥ ባዶ ነው፣ ወይም ጊዜያዊ ችግር ሊሆን ይችላል',
          );
        }
        return videos
            .map((v) => PlaylistVideoInfo(id: v.id.value, title: v.title, duration: v.duration))
            .toList();
      } on AppException {
        rethrow;
      } catch (e) {
        throw AppException('የፕሌይሊስት መረጃ ማግኘት አልተቻለም (Could not load playlist). ፕሌይሊስቱ ይፋዊ (public) መሆኑን ያረጋግጡ: $e');
      }
    }, attempts: 2);
  }

  Future<List<VideoSearchInfo>> searchVideos(String query) async {
    return _withRetry(() async {
      final results = await _yt.search.getVideos(query);
      return results
          .map((v) => VideoSearchInfo(
                id: v.id.value,
                title: v.title,
                author: v.author,
                duration: v.duration,
                thumbnailUrl: v.thumbnails.mediumResUrl,
              ))
          .toList();
    });
  }

  /// Resolves a *streamable* URL for a YouTube video without downloading it
  /// to disk — used to let the user preview a video before committing to a
  /// full download.
  Future<String> getPreviewStreamUrl(String videoIdOrUrl) async {
    return _withRetry(() async {
      try {
        final video = await _yt.videos.get(videoIdOrUrl);
        final manifest = await _yt.videos.streamsClient.getManifest(video.id);
        final muxed = manifest.muxed.toList()
          ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
        if (muxed.isEmpty) {
          throw AppException('ቅድመ-እይታ አይገኝም (No preview available for this video)');
        }
        return muxed.first.url.toString();
      } on AppException {
        rethrow;
      } catch (e) {
        throw AppException(_friendlyNetworkError(e));
      }
    }, attempts: 2);
  }

  Future<String> getSavePath() async {
    try {
      Directory baseDir;
      if (Platform.isAndroid) {
        final dir = await getExternalStorageDirectory();
        baseDir = dir ?? await getApplicationDocumentsDirectory();
      } else {
        baseDir = await getApplicationDocumentsDirectory();
      }

      final videosDir = Directory('${baseDir.path}/UtilityAppVideos');
      if (!await videosDir.exists()) {
        await videosDir.create(recursive: true);
      }
      return videosDir.path;
    } catch (e) {
      throw AppException('ማከማቻ ማቃኘት አልተቻለም (Could not access storage): $e');
    }
  }

  bool _isYoutubeUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('youtube.com') || u.contains('youtu.be');
  }

  Future<void> _saveToGallery(String filePath) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      var hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        hasAccess = await Gal.requestAccess();
      }
      if (!hasAccess) return;
      await Gal.putVideo(filePath, album: 'Utility App');
    } catch (_) {
      // The file at filePath is already safe on disk — a gallery-save
      // hiccup (permission denied, no space, etc.) must never fail the
      // download itself; the in-app library still has it either way.
    }
  }

  Future<String> download({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    final granted = await _permissions.ensureStoragePermission();
    if (!granted) {
      throw AppException('ማውረድ ከመጀመሩ በፊት የማከማቻ ፈቃድ ያስፈልጋል (Storage permission is required before downloading)');
    }

    try {
      if (_isYoutubeUrl(url)) {
        return await _downloadYoutube(url: url, fileName: fileName, savePath: savePath, onProgress: onProgress);
      }
      return await _downloadDirect(url: url, fileName: fileName, savePath: savePath, onProgress: onProgress);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(_friendlyNetworkError(e));
    }
  }

  Future<String> _downloadYoutube({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    File? partialFile;
    try {
      final video = await _yt.videos.get(url);
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);

      final muxedStreams = manifest.muxed.toList()
        ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));

      if (muxedStreams.isEmpty) {
        throw AppException('ለዚህ ቪዲዮ የተዋሃደ ዥረት አልተገኘም (No combined video+audio stream is available for this video)');
      }

      final streamInfo = muxedStreams.first;
      final stream = _yt.videos.streamsClient.get(streamInfo);

      final safeName = fileName.toLowerCase().endsWith('.mp4') ? fileName : '$fileName.mp4';
      final filePath = '$savePath/$safeName';
      final file = File(filePath);
      partialFile = file;
      final output = file.openWrite();

      final total = streamInfo.size.totalBytes;
      var received = 0;

      try {
        await for (final chunk in stream) {
          received += chunk.length;
          output.add(chunk);
          if (total > 0) onProgress(received / total);
        }
        await output.flush();
      } finally {
        await output.close();
      }

      await _saveToGallery(filePath);
      return filePath;
    } catch (e) {
      // Recovery: don't leave a half-written, unplayable file behind on failure.
      try {
        if (partialFile != null && await partialFile.exists()) {
          await partialFile.delete();
        }
      } catch (_) {}
      if (e is AppException) rethrow;
      throw AppException('YouTube ማውረድ አልተሳካም (YouTube download failed): $e');
    }
  }

  Future<String> _downloadDirect({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    final client = http.Client();
    File? partialFile;
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request).timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppException('ማውረድ አልተሳካም (Download failed: HTTP ${response.statusCode})');
      }

      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('text/html')) {
        throw AppException('ይህ አድራሻ ቀጥታ የቪዲዮ ፋይል አይደለም (This link points to a webpage, not a direct video file)');
      }

      final total = response.contentLength ?? 0;
      var received = 0;

      final filePath = '$savePath/$fileName';
      final file = File(filePath);
      partialFile = file;
      final sink = file.openWrite();

      try {
        await for (final chunk in response.stream) {
          received += chunk.length;
          sink.add(chunk);
          if (total > 0) onProgress(received / total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      await _saveToGallery(filePath);
      return filePath;
    } catch (e) {
      try {
        if (partialFile != null && await partialFile.exists()) {
          await partialFile.delete();
        }
      } catch (_) {}
      if (e is AppException) rethrow;
      throw AppException(_friendlyNetworkError(e));
    } finally {
      client.close();
    }
  }

  /// Reports the size of *temporary/cache* storage only — never the user's
  /// saved downloads folder, which is managed separately via [deleteFile].
  Future<int> getCacheSizeBytes() async {
    try {
      final dir = await getTemporaryDirectory();
      final cacheDir = Directory('${dir.path}/utility_app_cache');
      if (!await cacheDir.exists()) return 0;
      var size = 0;
      await for (final entry in cacheDir.list(recursive: true)) {
        if (entry is File) {
          try {
            size += await entry.length();
          } catch (_) {}
        }
      }
      return size;
    } catch (_) {
      return 0;
    }
  }

  /// Clears temporary cache data. Deliberately does NOT touch the user's
  /// saved downloads folder (see [getSavePath]) — clearing cache should
  /// never delete something the user chose to keep.
  Future<void> clearCache() async {
    try {
      final dir = await getTemporaryDirectory();
      final cacheDir = Directory('${dir.path}/utility_app_cache');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
      }
    } catch (e) {
      throw AppException('መሸጎጫውን ማጽዳት አልተቻለም (Could not clear cache): $e');
    }
  }

  void dispose() {
    try {
      _yt.close();
    } catch (_) {}
  }
}