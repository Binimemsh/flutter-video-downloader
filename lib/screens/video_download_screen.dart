import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/download_service.dart';
import '../services/permission_service.dart';
import 'video_search_screen.dart';
import 'playlist_download_screen.dart';
import 'video_preview_screen.dart';
import 'media_player_screen.dart';

class VideoDownloadScreen extends StatefulWidget {
  const VideoDownloadScreen({super.key});

  @override
  State<VideoDownloadScreen> createState() => _VideoDownloadScreenState();
}

class _VideoDownloadScreenState extends State<VideoDownloadScreen> {
  final _urlController = TextEditingController();
  final _downloadService = DownloadService();
  final _permissionService = PermissionService();

  bool _downloading = false;
  double _progress = 0;
  String? _error;
  String? _savedPath;

  @override
  void dispose() {
    _downloadService.dispose();
    _urlController.dispose();
    super.dispose();
  }

  String? _extractVideoId(String url) {
    final watch = RegExp(r'[?&]v=([a-zA-Z0-9_-]{6,})').firstMatch(url);
    if (watch != null) return watch.group(1);
    final short = RegExp(r'youtu\.be/([a-zA-Z0-9_-]{6,})').firstMatch(url);
    if (short != null) return short.group(1);
    return null;
  }

  Future<void> _pickFromSearch() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const VideoSearchScreen()),
    );
    if (result != null && mounted) {
      setState(() {
        _urlController.text = result;
        _error = null;
        _savedPath = null;
      });
    }
  }

  Future<void> _preview() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'እባክዎ አድራሻ ያስገቡ (Please enter a URL)');
      return;
    }
    final videoId = _extractVideoId(url) ?? url;

    try {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => VideoPreviewScreen(videoId: videoId, title: 'ቅድመ-እይታ (Preview)')),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _startDownload() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'እባክዎ አድራሻ ያስገቡ (Please enter a URL)');
      return;
    }

    if (_downloadService.isPlaylistUrl(url)) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistDownloadScreen(playlistUrl: url)));
      return;
    }

    setState(() {
      _error = null;
      _savedPath = null;
      _downloading = true;
      _progress = 0;
    });

    // Recovery mechanism: most failures here are transient network drops,
    // so retry the whole download a couple more times before giving up.
    const maxAttempts = 3;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final granted = await _permissionService.ensureStoragePermission();
        if (!granted) {
          throw Exception(
            'ማውረድ ከመጀመሩ በፊት የማከማቻ ፈቃድ ያስፈልጋል (Storage permission is required)\n'
            'ቅንብሮች ውስጥ ይፍቀዱ (Grant it from the Settings screen)',
          );
        }

        final savePath = await _downloadService.getSavePath();
        final ts = DateTime.now().millisecondsSinceEpoch;
        final fileName = 'video_$ts.mp4';

        final path = await _downloadService.download(
          url: url,
          fileName: fileName,
          savePath: savePath,
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        );

        if (!mounted) return;
        setState(() {
          _downloading = false;
          _savedPath = path;
        });
        return;
      } catch (e) {
        if (attempt == maxAttempts) {
          if (!mounted) return;
          setState(() {
            _downloading = false;
            _error = e.toString().replaceAll('Exception: ', '');
          });
        } else {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: 'የቪዲዮ አድራሻ ያስገቡ (Paste a video or playlist URL)',
                      prefixIcon: const Icon(Icons.link),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _pickFromSearch,
                      icon: const Icon(Icons.search),
                      label: Text('ፈልግ (Search for a video)', style: GoogleFonts.notoSansEthiopic()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _downloading ? null : _preview,
                          icon: const Icon(Icons.play_circle_outline),
                          label: Text('ቅድመ-እይታ (Preview)', style: GoogleFonts.notoSansEthiopic()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _downloading ? null : _startDownload,
                          icon: _downloading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.download),
                          label: Text('አውርድ (Download)', style: GoogleFonts.notoSansEthiopic(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_downloading) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: _progress == 0 ? null : _progress, minHeight: 8),
            ),
            const SizedBox(height: 6),
            Text('${(_progress * 100).toStringAsFixed(0)}%'),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade600),
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _startDownload,
                      icon: const Icon(Icons.refresh),
                      label: Text('እንደገና ሞክር (Try again)', style: GoogleFonts.notoSansEthiopic()),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_savedPath != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.green.shade50,
              child: ListTile(
                leading: Icon(Icons.check_circle, color: Colors.green.shade600),
                title: Text('ወርዷል! (Downloaded)', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
                subtitle: Text(_savedPath!.split('/').last, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MediaPlayerScreen.single(
                          file: DownloadedFile(
                            path: _savedPath!,
                            name: _savedPath!.split('/').last,
                            sizeBytes: 0,
                            modified: DateTime.now(),
                            isAudio: false,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}