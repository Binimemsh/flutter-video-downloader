import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../services/download_service.dart';
import 'playlist_download_screen.dart';
import 'video_search_screen.dart';
import 'media_player_screen.dart';

enum _LinkType { youtube, youtubePlaylist, tiktok, instagram, direct, unknown }

class VideoDownloadScreen extends StatefulWidget {
  const VideoDownloadScreen({super.key});
  @override
  State<VideoDownloadScreen> createState() => _VideoDownloadScreenState();
}

class _VideoDownloadScreenState extends State<VideoDownloadScreen> {
  final _urlController = TextEditingController();
  final _downloadService = DownloadService();
  bool _downloading = false;
  double _progress = 0;
  String? _error;
  String? _savedPath;
  Timer? _clipTimer;
  String? _clipboardSuggestion;
  _LinkType _linkType = _LinkType.unknown;

  static const _sampleUrl = 'https://download.samplelib.com/mp4/sample-5s.mp4';

  @override
  void initState() {
    super.initState();
    _urlController.addListener(_onUrlChanged);
    _startClipMonitor();
  }

  void _onUrlChanged() {
    final type = _detectLinkType(_urlController.text.trim());
    if (type != _linkType) setState(() => _linkType = type);
  }

  _LinkType _detectLinkType(String url) {
    if (url.isEmpty) return _LinkType.unknown;
    final u = url.toLowerCase();
    final isYoutube = u.contains('youtube.com') || u.contains('youtu.be');
    if (isYoutube && (u.contains('list=') || u.contains('/playlist'))) {
      return _LinkType.youtubePlaylist;
    }
    if (isYoutube) return _LinkType.youtube;
    if (u.contains('tiktok.com')) return _LinkType.tiktok;
    if (u.contains('instagram.com')) return _LinkType.instagram;
    if (u.startsWith('http')) return _LinkType.direct;
    return _LinkType.unknown;
  }

  void _startClipMonitor() {
    _clipTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_urlController.text.isEmpty && _clipboardSuggestion == null) {
        try {
          final data = await Clipboard.getData(Clipboard.kTextPlain);
          final text = data?.text?.trim();
          if (text != null && text.startsWith('http') && mounted) {
            setState(() => _clipboardSuggestion = text);
          }
        } catch (_) {}
      }
    });
  }

  void _useClipboardSuggestion() {
    if (_clipboardSuggestion == null) return;
    _urlController.text = _clipboardSuggestion!;
    setState(() => _clipboardSuggestion = null);
  }

  Future<void> _openSearch() async {
    final pickedUrl = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const VideoSearchScreen()),
    );
    if (pickedUrl != null && mounted) {
      _urlController.text = pickedUrl;
    }
  }

  Future<void> _paste() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text != null) {
        _urlController.text = text.trim();
        setState(() => _clipboardSuggestion = null);
      }
    } catch (_) {}
  }

  Future<void> _download() async {
    final url = _urlController.text.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      setState(() => _error = 'ልክ ያልሆነ አድራሻ — http ወይም https ማስገባት አለበት\n(Enter a valid URL starting with http)');
      return;
    }

    if (_downloadService.isPlaylistUrl(url)) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PlaylistDownloadScreen(playlistUrl: url)),
      );
      return;
    }

    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
      _savedPath = null;
    });

    try {
      final savePath = await _downloadService.getSavePath();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final name = 'video_$ts.mp4';

      final path = await _downloadService.download(
        url: url,
        fileName: name,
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Widget _linkTypeChip() {
    late final IconData icon;
    late final String label;
    late final Color color;
    late final bool supported;

    switch (_linkType) {
      case _LinkType.youtubePlaylist:
        icon = Icons.playlist_play;
        label = 'YouTube Playlist';
        color = Colors.red;
        supported = true;
        break;
      case _LinkType.youtube:
        icon = Icons.smart_display_rounded;
        label = 'YouTube';
        color = Colors.red;
        supported = true;
        break;
      case _LinkType.tiktok:
        icon = Icons.music_note_rounded;
        label = 'TikTok';
        color = Colors.black87;
        supported = false;
        break;
      case _LinkType.instagram:
        icon = Icons.camera_alt_rounded;
        label = 'Instagram';
        color = Colors.purple;
        supported = false;
        break;
      case _LinkType.direct:
        icon = Icons.insert_link_rounded;
        label = 'Direct video link';
        color = Colors.green;
        supported = true;
        break;
      case _LinkType.unknown:
        return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(width: 8),
          Icon(
            supported ? Icons.check_circle : Icons.info_outline,
            size: 14,
            color: supported ? Colors.green : Colors.orange.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            supported ? 'ይሰራል' : 'እስካሁን አይሰራም',
            style: TextStyle(fontSize: 11, color: supported ? Colors.green.shade700 : Colors.orange.shade800),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideX(begin: -0.05);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 130,
            pinned: true,
            backgroundColor: Colors.red.shade600,
            actions: [
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                tooltip: 'ስም ፈልግ (Search by name)',
                onPressed: _openSearch,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Text(
                'ቪዲዮ አውርድ',
                style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.red.shade400, Colors.red.shade700, Colors.deepOrange.shade800],
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 16),
                    child: Icon(Icons.download_rounded, color: Colors.white.withOpacity(0.18), size: 90),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Clipboard suggestion banner
                if (_clipboardSuggestion != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.indigo.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.link_rounded, color: Colors.indigo.shade400, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'ከቅንጥብ ሰሌዳ ላይ አድራሻ ተገኝቷል',
                            style: GoogleFonts.notoSansEthiopic(fontSize: 13, color: Colors.indigo.shade700),
                          ),
                        ),
                        TextButton(
                          onPressed: _useClipboardSuggestion,
                          child: const Text('ተጠቀም'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _clipboardSuggestion = null),
                        ),
                      ],
                    ),
                  ).animate().fadeIn().slideY(begin: -0.2),

                // Input card
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'የቪዲዮ አድራሻ ያስገቡ',
                          style: GoogleFonts.notoSansEthiopic(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _urlController,
                          decoration: InputDecoration(
                            hintText: 'https://...',
                            prefixIcon: const Icon(Icons.link),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_urlController.text.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.clear, size: 20),
                                    onPressed: () => setState(() => _urlController.clear()),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.paste_rounded),
                                  onPressed: _paste,
                                  tooltip: 'ለጥፍ (Paste)',
                                ),
                              ],
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        _linkTypeChip(),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _openSearch,
                            icon: const Icon(Icons.search, size: 18),
                            label: Text(
                              'ወይም በስም ፈልግ (Or search by name)',
                              style: GoogleFonts.notoSansEthiopic(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _downloading ? null : _download,
                            icon: _downloading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : Icon(_linkType == _LinkType.youtubePlaylist
                                    ? Icons.playlist_play
                                    : Icons.download_rounded),
                            label: Text(
                              _downloading
                                  ? 'በማውረድ ላይ...'
                                  : (_linkType == _LinkType.youtubePlaylist ? 'ዝርዝር ክፈት' : 'አውርድ'),
                              style: GoogleFonts.notoSansEthiopic(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn().slideY(begin: 0.05),

                // Progress
                if (_downloading) ...[
                  const SizedBox(height: 16),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _progress,
                              minHeight: 10,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade400),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${(_progress * 100).toInt()}%',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(),
                ],

                // Error
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade600),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_error!, style: TextStyle(color: Colors.red.shade700, fontSize: 13, height: 1.4)),
                        ),
                      ],
                    ),
                  ).animate().shake(),
                ],

                // Success
                if (_savedPath != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.green.shade400, Colors.green.shade700]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.white, size: 36),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ውርድ ተጠናቅቋል!',
                                style: GoogleFonts.notoSansEthiopic(
                                    fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _savedPath!.split('/').last,
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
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
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: const Text('አጫውት'),
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.green.shade700,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn().slideY(begin: 0.1),
                ],

                const SizedBox(height: 20),

                // Supported sources info
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.indigo.shade400, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'የሚደገፉ አድራሻዎች',
                              style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _supportRow('ቀጥታ የቪዲዮ ማስፈንጠሪያ (.mp4, .webm)', true),
                        _supportRow('YouTube', true),
                        _supportRow('YouTube Playlist', true),
                        _supportRow('TikTok', false),
                        _supportRow('Instagram', false),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            _urlController.text = _sampleUrl;
                            setState(() => _clipboardSuggestion = null);
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(Icons.play_circle_outline, size: 16, color: Colors.blue.shade600),
                                const SizedBox(width: 6),
                                Text(
                                  'የሙከራ ቪዲዮ ገባ (Try a sample link)',
                                  style: TextStyle(fontSize: 12, color: Colors.blue.shade600, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 20),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _supportRow(String label, bool supported) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            supported ? Icons.check_circle : Icons.remove_circle_outline,
            size: 16,
            color: supported ? Colors.green : Colors.grey.shade400,
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, color: supported ? Colors.black87 : Colors.grey.shade500)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _clipTimer?.cancel();
    _urlController.removeListener(_onUrlChanged);
    _urlController.dispose();
    super.dispose();
  }
}