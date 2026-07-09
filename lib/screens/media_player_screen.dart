import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../services/download_service.dart';

class MediaPlayerScreen extends StatefulWidget {
  final DownloadedFile file;
  const MediaPlayerScreen({super.key, required this.file});

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = true;
  String? _error;

  // Simple state for the custom audio UI, kept in sync via the
  // VideoPlayerController's own listener (_audioListener) rather than a timer.
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final controller = VideoPlayerController.file(File(widget.file.path));
      await controller.initialize();

      if (!mounted) return;

      if (widget.file.isAudio) {
        _videoController = controller;
        _duration = controller.value.duration;
        controller.addListener(_audioListener);
        setState(() => _loading = false);
      } else {
        _videoController = controller;
        _chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: true,
          looping: false,
          allowFullScreen: true,
          allowMuting: true,
          materialProgressColors: ChewieProgressColors(
            playedColor: Colors.red.shade600,
            handleColor: Colors.red.shade600,
            bufferedColor: Colors.red.shade100,
            backgroundColor: Colors.grey.shade300,
          ),
        );
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'ፋይሉን ማጫወት አልተቻለም (Could not play this file): $e';
      });
    }
  }

  void _audioListener() {
    final controller = _videoController;
    if (controller == null || !mounted) return;
    setState(() {
      _position = controller.value.position;
      _duration = controller.value.duration;
      _isPlaying = controller.value.isPlaying;
    });
  }

  void _togglePlayPause() {
    final controller = _videoController;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.file.isAudio ? Colors.grey.shade50 : Colors.black,
      appBar: AppBar(
        backgroundColor: widget.file.isAudio ? Colors.red.shade600 : Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.file.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.notoSansEthiopic(fontSize: 15),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade400, size: 48),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)),
                      ],
                    ),
                  ),
                )
              : widget.file.isAudio
                  ? _buildAudioPlayer()
                  : Center(
                      child: AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: Chewie(controller: _chewieController!),
                      ),
                    ),
    );
  }

  Widget _buildAudioPlayer() {
    final progress = _duration.inMilliseconds == 0 ? 0.0 : _position.inMilliseconds / _duration.inMilliseconds;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.red.shade300, Colors.deepOrange.shade600]),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 10)),
              ],
            ),
            child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 90),
          ),
          const SizedBox(height: 40),
          Text(
            widget.file.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.notoSansEthiopic(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: progress.clamp(0.0, 1.0),
              activeColor: Colors.red.shade600,
              inactiveColor: Colors.grey.shade300,
              onChanged: (value) {
                final target = Duration(milliseconds: (value * _duration.inMilliseconds).round());
                _videoController?.seekTo(target);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_formatDuration(_position), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                Text(_formatDuration(_duration), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.replay_10_rounded),
                onPressed: () {
                  final target = _position - const Duration(seconds: 10);
                  _videoController?.seekTo(target < Duration.zero ? Duration.zero : target);
                },
              ),
              const SizedBox(width: 16),
              Container(
                decoration: BoxDecoration(color: Colors.red.shade600, shape: BoxShape.circle),
                child: IconButton(
                  iconSize: 44,
                  color: Colors.white,
                  icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  onPressed: _togglePlayPause,
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.forward_10_rounded),
                onPressed: () {
                  final target = _position + const Duration(seconds: 10);
                  _videoController?.seekTo(target > _duration ? _duration : target);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _videoController?.removeListener(_audioListener);
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }
}