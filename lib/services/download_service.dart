import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;
import 'package:gal/gal.dart';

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

/// Handles saving downloaded videos to disk.
///
/// Supports two sources:
/// 1. Direct video file links (.mp4, .webm, etc.) — plain HTTP streaming download.
/// 2. YouTube links — resolved via youtube_explode_dart, which parses the
///    YouTube page/player response to find the actual media stream URLs.
///    (YouTube pages never serve raw video bytes at the watch URL itself —
///    that's why a plain HTTP GET on a youtube.com link only ever downloads HTML.)
class DownloadService {
  final yt.YoutubeExplode _yt = yt.YoutubeExplode();

  bool isPlaylistUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('list=') || u.contains('/playlist');
  }

  static const _audioExtensions = ['.mp3', '.m4a', '.aac', '.wav', '.ogg'];

  /// Lists every file this app has saved (in its own storage folder),
  /// newest first, for the in-app library/player screen.
  Future<List<DownloadedFile>> listDownloadedFiles() async {
    final savePath = await getSavePath();
    final dir = Directory(savePath);
    if (!await dir.exists()) return [];

    final entries = await dir.list().toList();
    final files = <DownloadedFile>[];

    for (final entry in entries) {
      if (entry is! File) continue;
      final ext = entry.path.toLowerCase().substring(entry.path.lastIndexOf('.'));
      final isMedia = ext == '.mp4' ||
          ext == '.webm' ||
          ext == '.mov' ||
          ext == '.mkv' ||
          _audioExtensions.contains(ext);
      if (!isMedia) continue;

      final stat = await entry.stat();
      files.add(DownloadedFile(
        path: entry.path,
        name: entry.path.split('/').last,
        sizeBytes: stat.size,
        modified: stat.modified,
        isAudio: _audioExtensions.contains(ext),
      ));
    }

    files.sort((a, b) => b.modified.compareTo(a.modified));
    return files;
  }

  /// Renames a downloaded file in place. Keeps the original extension
  /// regardless of what's typed, and refuses to overwrite an existing file.
  Future<String> renameFile(String oldPath, String newName) async {
    final oldFile = File(oldPath);
    if (!await oldFile.exists()) {
      throw Exception('ፋይሉ አልተገኘም (File not found)');
    }

    final dir = oldFile.parent.path;
    final ext = oldPath.substring(oldPath.lastIndexOf('.'));
    var safeName = newName.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (safeName.isEmpty) {
      throw Exception('ስም ባዶ መሆን የለበትም (Name cannot be empty)');
    }
    if (!safeName.toLowerCase().endsWith(ext.toLowerCase())) {
      safeName = '$safeName$ext';
    }

    final newPath = '$dir/$safeName';
    if (newPath == oldPath) return oldPath;
    if (await File(newPath).exists()) {
      throw Exception('ይህ ስም ቀድሞውኑ ጥቅም ላይ ውሏል (A file with this name already exists)');
    }

    final renamed = await oldFile.rename(newPath);
    return renamed.path;
  }

  /// Deletes a downloaded file from the app's own storage.
  /// Note: this does not remove any copy already saved to the system
  /// gallery via _saveToGallery — those live under the phone's own
  /// Gallery/Movies management, separate from the app's library list.
  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Copies a video/audio file picked from local device storage into the
  /// app's own downloads folder, so it shows up in the in-app library.
  Future<String> importLocalFile(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw Exception('ምንጭ ፋይል አልተገኘም (Source file not found)');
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
  }

  /// Pulls the playlist ID out of any URL shape — a pure playlist URL
  /// (youtube.com/playlist?list=PLxxx), or a watch URL that happens to be
  /// playing a video from within a playlist (youtube.com/watch?v=xxx&list=PLxxx).
  /// Passing the raw watch URL straight to playlists.get() was the bug that
  /// caused "can't load playlist" — that method expects just the ID/playlist URL.
  String? _extractPlaylistId(String url) {
    final match = RegExp(r'[?&]list=([a-zA-Z0-9_-]+)').firstMatch(url);
    return match?.group(1);
  }

  /// Fetches the list of videos in a YouTube playlist (title + duration only,
  /// no streams resolved yet — that happens per-video when actually downloading).
  Future<List<PlaylistVideoInfo>> getPlaylistVideos(String url) async {
    final listId = _extractPlaylistId(url) ?? url.trim();

    if (listId == 'WL' || listId == 'LL') {
      throw Exception(
        'የግል ዝርዝሮች (Watch Later ወይም Liked videos) በዚህ መንገድ ማውረድ አይቻልም\n'
        '(Private lists like Watch Later or Liked Videos can\'t be accessed this way — '
        'they aren\'t public, so no app other than YouTube itself, signed into your '
        'account, can read them)',
      );
    }

    try {
      final playlist = await _yt.playlists.get(listId);
      final videos = await _yt.playlists.getVideos(playlist.id).toList();
      if (videos.isEmpty) {
        throw Exception(
          'ይህ ፕሌይሊስት ምንም ቪዲዮ አላገኘንም (Got zero videos back for this playlist).\n'
          'ወይ በእርግጥ ባዶ ነው፣ ወይም ጊዜያዊ ችግር ሊሆን ይችላል — እንደገና ይሞክሩ\n'
          '(It may genuinely be empty, or this may be a transient issue — try again)',
        );
      }
      return videos
          .map((v) => PlaylistVideoInfo(id: v.id.value, title: v.title, duration: v.duration))
          .toList();
    } catch (e) {
      if (e.toString().contains('የግል ዝርዝሮች')) rethrow;
      throw Exception(
        'የፕሌይሊስት መረጃ ማግኘት አልተቻለም (Could not load playlist).\n'
        'ፕሌይሊስቱ ይፋዊ (public) መሆኑን ያረጋግጡ።\n'
        'ዝርዝር ስህተት (details): $e',
      );
    }
  }

  /// Searches YouTube for videos matching a text query — lets the user pick
  /// something by name instead of needing to already have a link.
  Future<List<VideoSearchInfo>> searchVideos(String query) async {
    Object? lastError;
    // Retry once — a ClientException here is most often a transient network
    // hiccup (dropped wifi/mobile data mid-request), not a code bug.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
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
      } catch (e) {
        lastError = e;
        if (attempt == 0) await Future.delayed(const Duration(seconds: 1));
      }
    }
    throw Exception('ፍለጋ አልተሳካም (Search failed) — የኢንተርኔት ግንኙነትዎን ያረጋግጡ (check your internet connection): $lastError');
  }

  /// Returns a writable directory to stage videos in before they're copied
  /// into the real, visible gallery.
  Future<String> getSavePath() async {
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
  }

  bool _isYoutubeUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('youtube.com') || u.contains('youtu.be');
  }

  /// Copies the downloaded file into the phone's real, visible Gallery/Movies
  /// collection via Android's MediaStore (or iOS Photos), through the `gal`
  /// package. Without this step, files only exist in the app's private
  /// sandbox folder (Android/data/<package>/...), which the Gallery app and
  /// most file managers can't see — that's why downloads were succeeding
  /// but looking like they were never actually saved anywhere.
  /// This never throws: the file is already safe on disk at [filePath], so a
  /// gallery-save hiccup (permission denied, no space, etc.) doesn't fail
  /// the download itself — the in-app "Open" button still works either way.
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
      // Swallow — the original file at filePath is untouched either way.
    }
  }

  Future<String> download({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    if (_isYoutubeUrl(url)) {
      return _downloadYoutube(
        url: url,
        fileName: fileName,
        savePath: savePath,
        onProgress: onProgress,
      );
    }
    return _downloadDirect(
      url: url,
      fileName: fileName,
      savePath: savePath,
      onProgress: onProgress,
    );
  }

  Future<String> _downloadYoutube({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    try {
      final video = await _yt.videos.get(url);
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);

      // Muxed streams contain both video and audio in one file, so no
      // merging step is needed. Pick the highest-bitrate muxed option.
      final muxedStreams = manifest.muxed.toList()
        ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));

      if (muxedStreams.isEmpty) {
        throw Exception(
          'ለዚህ ቪዲዮ የተዋሃደ ዥረት አልተገኘም (No combined video+audio stream is available for this video)',
        );
      }

      final streamInfo = muxedStreams.first;
      final stream = _yt.videos.streamsClient.get(streamInfo);

      final safeName = fileName.toLowerCase().endsWith('.mp4') ? fileName : '$fileName.mp4';
      final filePath = '$savePath/$safeName';
      final file = File(filePath);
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
      throw Exception('YouTube ማውረድ አልተሳካም: $e');
    }
  }

  Future<String> _downloadDirect({
    required String url,
    required String fileName,
    required String savePath,
    required ProgressCallback onProgress,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('ማውረድ አልተሳካም (Download failed: HTTP ${response.statusCode})');
      }

      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('text/html')) {
        throw Exception(
          'ይህ አድራሻ ቀጥታ የቪዲዮ ፋይል አይደለም (This link points to a webpage, not a direct video file)',
        );
      }

      final total = response.contentLength ?? 0;
      var received = 0;

      final filePath = '$savePath/$fileName';
      final file = File(filePath);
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
    } finally {
      client.close();
    }
  }

  void dispose() {
    _yt.close();
  }
}