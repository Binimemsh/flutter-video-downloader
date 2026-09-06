import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/download_service.dart';
import 'video_preview_screen.dart';

class VideoSearchScreen extends StatefulWidget {
  const VideoSearchScreen({super.key});

  @override
  State<VideoSearchScreen> createState() => _VideoSearchScreenState();
}

class _VideoSearchScreenState extends State<VideoSearchScreen> {
  final _searchController = TextEditingController();
  final _downloadService = DownloadService();
  List<VideoSearchInfo> _results = [];
  bool _loading = false;
  String? _error;
  bool _searchedOnce = false;

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _searchedOnce = true;
    });

    try {
      final results = await _downloadService.searchVideos(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Before committing to a download, let the user choose to preview the
  /// video first or go straight to picking it for download.
  Future<void> _onVideoTapped(VideoSearchInfo video) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: Text('መጀመሪያ ይመልከቱ (Preview first)', style: GoogleFonts.notoSansEthiopic()),
              onTap: () => Navigator.pop(sheetContext, 'preview'),
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: Text('ይህን ምረጥ (Select for download)', style: GoogleFonts.notoSansEthiopic()),
              onTap: () => Navigator.pop(sheetContext, 'select'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || choice == null) return;

    if (choice == 'select') {
      Navigator.pop(context, 'https://www.youtube.com/watch?v=${video.id}');
      return;
    }

    if (choice == 'preview') {
      final wantsDownload = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => VideoPreviewScreen(videoId: video.id, title: video.title)),
      );
      if (!mounted) return;
      if (wantsDownload == true) {
        Navigator.pop(context, 'https://www.youtube.com/watch?v=${video.id}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.red.shade600,
        title: Text('ቪዲዮ ፈልግ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'የቪዲዮ ስም ያስገቡ... (Search videos by name)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade400, size: 40),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _search,
                            icon: const Icon(Icons.refresh),
                            label: Text('እንደገና ሞክር (Retry)', style: GoogleFonts.notoSansEthiopic()),
                          ),
                        ],
                      ),
                    ),
                  )
                : !_searchedOnce
                    ? Center(
                        child: Text(
                          'ለመፈለግ ቃል ያስገቡ (Type something to search)',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      )
                    : (_results.isEmpty && !_loading)
                        ? Center(
                            child: Text('ምንም ውጤት አልተገኘም (No results)', style: TextStyle(color: Colors.grey.shade500)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: _results.length,
                            itemBuilder: (context, index) {
                              final video = _results[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(8),
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: video.thumbnailUrl != null
                                        ? Image.network(
                                            video.thumbnailUrl!,
                                            width: 100,
                                            height: 60,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              width: 100,
                                              height: 60,
                                              color: Colors.grey.shade300,
                                              child: const Icon(Icons.movie, color: Colors.grey),
                                            ),
                                          )
                                        : Container(
                                            width: 100,
                                            height: 60,
                                            color: Colors.grey.shade300,
                                            child: const Icon(Icons.movie, color: Colors.grey),
                                          ),
                                  ),
                                  title: Text(
                                    video.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    '${video.author} • ${_formatDuration(video.duration)}',
                                    style: const TextStyle(fontSize: 12),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: const Icon(Icons.more_vert),
                                  onTap: () => _onVideoTapped(video),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _downloadService.dispose();
    _searchController.dispose();
    super.dispose();
  }
}