import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/download_service.dart';
import '../utils/app_snackbar.dart';
import 'media_player_screen.dart';

enum _ItemStatus { pending, downloading, done, error }

class PlaylistDownloadScreen extends StatefulWidget {
  final String playlistUrl;
  const PlaylistDownloadScreen({super.key, required this.playlistUrl});

  @override
  State<PlaylistDownloadScreen> createState() => _PlaylistDownloadScreenState();
}

class _PlaylistDownloadScreenState extends State<PlaylistDownloadScreen> {
  final _downloadService = DownloadService();
  List<PlaylistVideoInfo> _videos = [];
  final Set<String> _selected = {};
  final Map<String, _ItemStatus> _status = {};
  final Map<String, double> _itemProgress = {};
  final Map<String, String> _savedPaths = {};
  final Map<String, String> _itemErrors = {};
  bool _loading = true;
  bool _downloadingAll = false;
  int _doneCount = 0;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPlaylist();
  }

  Future<void> _loadPlaylist() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final videos = await _downloadService.getPlaylistVideos(widget.playlistUrl);
      if (!mounted) return;
      setState(() {
        _videos = videos;
        _selected.addAll(videos.map((v) => v.id));
        for (final v in videos) {
          _status[v.id] = _ItemStatus.pending;
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _toggleAll(bool selectAll) {
    setState(() {
      _selected.clear();
      if (selectAll) _selected.addAll(_videos.map((v) => v.id));
    });
  }

  Future<void> _downloadOne(PlaylistVideoInfo video, String savePath) async {
    setState(() {
      _status[video.id] = _ItemStatus.downloading;
      _itemErrors.remove(video.id);
    });

    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final safeTitle = video.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final truncated = safeTitle.length > 60 ? safeTitle.substring(0, 60) : safeTitle;
      final fileName = '${truncated}_$ts.mp4';

      final path = await _downloadService.download(
        url: 'https://www.youtube.com/watch?v=${video.id}',
        fileName: fileName,
        savePath: savePath,
        onProgress: (p) {
          if (mounted) setState(() => _itemProgress[video.id] = p);
        },
      );

      if (!mounted) return;
      setState(() {
        _status[video.id] = _ItemStatus.done;
        _savedPaths[video.id] = path;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status[video.id] = _ItemStatus.error;
        _itemErrors[video.id] = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _retryOne(PlaylistVideoInfo video) async {
    try {
      final savePath = await _downloadService.getSavePath();
      await _downloadOne(video, savePath);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status[video.id] = _ItemStatus.error;
        _itemErrors[video.id] = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _downloadSelected() async {
    final toDownload = _videos.where((v) => _selected.contains(v.id)).toList();
    if (toDownload.isEmpty) return;

    setState(() {
      _downloadingAll = true;
      _doneCount = 0;
    });

    String savePath;
    try {
      savePath = await _downloadService.getSavePath();
    } catch (e) {
      if (!mounted) return;
      setState(() => _downloadingAll = false);
      AppSnackBar.showError(context, e.toString().replaceAll('Exception: ', ''));
      return;
    }

    for (final video in toDownload) {
      if (!mounted) return;
      await _downloadOne(video, savePath);
      if (!mounted) return;
      setState(() => _doneCount++);
    }

    if (!mounted) return;
    setState(() => _downloadingAll = false);
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildTrailing(BuildContext context, PlaylistVideoInfo video, _ItemStatus status) {
    switch (status) {
      case _ItemStatus.done:
        return IconButton(
          icon: const Icon(Icons.play_circle_fill, color: Colors.green),
          tooltip: 'አጫውት (Play)',
          onPressed: () {
            final path = _savedPaths[video.id];
            if (path == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MediaPlayerScreen.single(
                  file: DownloadedFile(
                    path: path,
                    name: path.split('/').last,
                    sizeBytes: 0,
                    modified: DateTime.now(),
                    isAudio: false,
                  ),
                ),
              ),
            );
          },
        );
      case _ItemStatus.error:
        return IconButton(
          icon: const Icon(Icons.refresh, color: Colors.red),
          tooltip: 'እንደገና ሞክር (Retry)',
          onPressed: _downloadingAll ? null : () => _retryOne(video),
        );
      case _ItemStatus.downloading:
        return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case _ItemStatus.pending:
        return const Icon(Icons.schedule, color: Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text('ፕሌይሊስት', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.red.shade600,
        actions: [
          if (!_loading && _loadError == null)
            PopupMenuButton<bool>(
              onSelected: _toggleAll,
              icon: const Icon(Icons.checklist, color: Colors.white),
              itemBuilder: (_) => [
                const PopupMenuItem(value: true, child: Text('ሁሉንም ምረጥ (Select all)')),
                const PopupMenuItem(value: false, child: Text('ሁሉንም አጥፋ (Deselect all)')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade400, size: 48),
                        const SizedBox(height: 12),
                        Text(_loadError!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _loadPlaylist,
                          icon: const Icon(Icons.refresh),
                          label: Text('እንደገና ሞክር (Retry)', style: GoogleFonts.notoSansEthiopic()),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      color: Colors.white,
                      child: Row(
                        children: [
                          Icon(Icons.playlist_play, color: Colors.red.shade400),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_selected.length} / ${_videos.length} ተመርጠዋል',
                              style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (_downloadingAll)
                            Text(
                              '$_doneCount/${_selected.length}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _videos.length,
                        itemBuilder: (context, index) {
                          final video = _videos[index];
                          final status = _status[video.id] ?? _ItemStatus.pending;
                          final progress = _itemProgress[video.id] ?? 0.0;
                          final error = _itemErrors[video.id];

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: ListTile(
                              leading: Checkbox(
                                value: _selected.contains(video.id),
                                onChanged: _downloadingAll
                                    ? null
                                    : (checked) {
                                        setState(() {
                                          if (checked == true) {
                                            _selected.add(video.id);
                                          } else {
                                            _selected.remove(video.id);
                                          }
                                        });
                                      },
                              ),
                              title: Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: status == _ItemStatus.downloading
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(value: progress == 0 ? null : progress),
                                      ),
                                    )
                                  : (status == _ItemStatus.error && error != null)
                                      ? Text(error, style: TextStyle(fontSize: 11, color: Colors.red.shade700), maxLines: 2, overflow: TextOverflow.ellipsis)
                                      : Text(_formatDuration(video.duration), style: const TextStyle(fontSize: 12)),
                              trailing: _buildTrailing(context, video, status),
                            ),
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _downloadingAll || _selected.isEmpty ? null : _downloadSelected,
                            icon: _downloadingAll
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.download_rounded),
                            label: Text(
                              _downloadingAll
                                  ? 'በማውረድ ላይ... ($_doneCount/${_selected.length})'
                                  : 'የተመረጡትን አውርድ (${_selected.length})',
                              style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.w600),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  @override
  void dispose() {
    _downloadService.dispose();
    super.dispose();
  }
}
