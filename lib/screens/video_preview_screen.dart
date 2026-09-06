import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/download_service.dart';

/// Lets the user watch a video before deciding to download it. Streams
/// directly from the resolved source URL — nothing is written to disk here.
/// Returns `true` via Navigator.pop if the user taps "Download".
class VideoPreviewScreen extends StatefulWidget {
  final String videoId;
  final String title;
  const VideoPreviewScreen({super.key, required this.videoId, required this.title});

  @override
  State<VideoPreviewScreen> createState() => _VideoPreviewScreenState();
}

class _VideoPreviewScreenState extends State<VideoPreviewScreen> {
  final _downloadService = DownloadService();
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final streamUrl = await _downloadService.getPreviewStreamUrl(widget.videoId);
      final controller = VideoPlayerController.networkUrl(Uri.parse(streamUrl));
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }

      // Keep the screen awake while previewing — nobody wants the phone to
      // lock mid-preview and have to unlock it just to keep watching.
      await WakelockPlus.enable();

      setState(() {
        _videoController = controller;
        _chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: true,
          looping: false,
          errorBuilder: (context, errorMessage) => Center(
            child: Text(errorMessage, style: const TextStyle(color: Colors.white)),
          ),
        );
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

  Future<void> _retry() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _load();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.red.shade600,
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.notoSansEthiopic(color: Colors.white, fontSize: 15),
        ),
      ),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator(color: Colors.white)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade300, size: 48),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh),
                          label: Text('እንደገና ሞክር (Retry)', style: GoogleFonts.notoSansEthiopic()),
                        ),
                      ],
                    ),
                  )
                : AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio == 0 ? 16 / 9 : _videoController!.value.aspectRatio,
                    child: Chewie(controller: _chewieController!),
                  ),
      ),
      floatingActionButton: (_loading || _error != null)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Colors.red.shade600,
              icon: const Icon(Icons.download),
              label: Text('አውርድ (Download)', style: GoogleFonts.notoSansEthiopic(color: Colors.white)),
              onPressed: () => Navigator.pop(context, true),
            ),
    );
  }
}