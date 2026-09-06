import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/download_service.dart';

/// Plays a downloaded file, or steps through a playlist of them.
///
/// Video playback keeps the screen awake (via wakelock_plus) so it doesn't
/// lock mid-watch. Audio files — and video files switched into "listen as
/// audio" mode — play through just_audio/audio_service instead, which keeps
/// a background media session alive so playback continues after the screen
/// locks (video_player alone is paused by the OS the moment the app is
/// backgrounded).
class MediaPlayerScreen extends StatefulWidget {
  final List<DownloadedFile> playlist;
  final int initialIndex;

  const MediaPlayerScreen({super.key, required this.playlist, this.initialIndex = 0});

  MediaPlayerScreen.single({super.key, required DownloadedFile file})
      : playlist = [file],
        initialIndex = 0;

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  final _downloadService = DownloadService();

  late int _index;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  AudioPlayer? _audioPlayer;

  bool _audioModeForVideo = false;
  bool _loading = true;
  String? _error;

  DownloadedFile get _current => widget.playlist[_index];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.playlist.length - 1);
    _openCurrent();
  }

  Future<void> _openCurrent() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _disposeControllers();

    try {
      if (_current.isAudio) {
        await _openAsAudio(_current.path);
      } else {
        await _openAsVideo(_current.path);
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'ማጫወት አልተቻለም (Could not play this file): ${e.toString().replaceAll('Exception: ', '')}';
      });
    }
  }

  Future<void> _openAsVideo(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw Exception('ፋይሉ አልተገኘም (File not found)');
    }
    final controller = VideoPlayerController.file(file);
    await controller.initialize();
    if (!mounted) {
      controller.dispose();
      return;
    }
    // Keep the screen on for as long as an actual video is on-screen and playing.
    await WakelockPlus.enable();
    _videoController = controller;
    _chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: true,
      looping: false,
      errorBuilder: (context, msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.white))),
    );
    setState(() {});
  }

  Future<void> _openAsAudio(String path) async {
    // No wakelock needed for audio-only playback — audio_service's
    // foreground media session is what keeps this alive in the background,
    // not a screen-on lock (which would defeat the point of listening
    // with the screen off).
    await WakelockPlus.disable();
    final player = AudioPlayer();
    await player.setFilePath(path);
    await player.play();
    _audioPlayer = player;
    setState(() {});
  }

  /// Switches a currently-playing video to audio-only playback, so it keeps
  /// going even after the screen locks.
  Future<void> _switchToAudioMode() async {
    final position = _videoController?.value.position ?? Duration.zero;
    _chewieController?.dispose();
    await _videoController?.dispose();
    _videoController = null;
    _chewieController = null;

    try {
      await _openAsAudio(_current.path);
      await _audioPlayer?.seek(position);
      if (!mounted) return;
      setState(() => _audioModeForVideo = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'ወደ ኦዲዮ መቀየር አልተቻለም (Could not switch to audio): $e');
    }
  }

  Future<void> _switchBackToVideoMode() async {
    final position = _audioPlayer?.position ?? Duration.zero;
    await _audioPlayer?.dispose();
    _audioPlayer = null;

    try {
      await _openAsVideo(_current.path);
      await _videoController?.seekTo(position);
      if (!mounted) return;
      setState(() => _audioModeForVideo = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'ወደ ቪዲዮ መመለስ አልተቻለም (Could not switch back to video): $e');
    }
  }

  Future<void> _disposeControllers() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    _chewieController?.dispose();
    _chewieController = null;
    try {
      await _videoController?.dispose();
    } catch (_) {}
    _videoController = null;
    try {
      await _audioPlayer?.dispose();
    } catch (_) {}
    _audioPlayer = null;
  }

  Future<void> _next() async {
    if (_index >= widget.playlist.length - 1) return;
    setState(() {
      _index++;
      _audioModeForVideo = false;
    });
    await _openCurrent();
  }

  Future<void> _previous() async {
    if (_index <= 0) return;
    setState(() {
      _index--;
      _audioModeForVideo = false;
    });
    await _openCurrent();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('ማጥፋት? (Delete?)', style: GoogleFonts.notoSansEthiopic()),
        content: Text(_current.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('ተወው (Cancel)')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('አጥፋ (Delete)'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _downloadService.deleteFile(_current.path);
      if (!mounted) return;
      // Tells the caller (library screen) to refresh its list.
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAudioNow = _current.isAudio || _audioModeForVideo;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.grey.shade900,
        title: Text(
          _current.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.notoSansEthiopic(color: Colors.white, fontSize: 15),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.delete, color: Colors.white), onPressed: _delete),
        ],
      ),
      body: SafeArea(
        child: Center(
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
                            onPressed: _openCurrent,
                            icon: const Icon(Icons.refresh),
                            label: Text('እንደገና ሞክር (Retry)', style: GoogleFonts.notoSansEthiopic()),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isAudioNow)
                          _buildAudioUi()
                        else
                          AspectRatio(
                            aspectRatio:
                                _videoController!.value.aspectRatio == 0 ? 16 / 9 : _videoController!.value.aspectRatio,
                            child: Chewie(controller: _chewieController!),
                          ),
                        const SizedBox(height: 16),
                        if (!_current.isAudio)
                          TextButton.icon(
                            onPressed: _audioModeForVideo ? _switchBackToVideoMode : _switchToAudioMode,
                            icon: Icon(_audioModeForVideo ? Icons.videocam : Icons.headphones, color: Colors.white),
                            label: Text(
                              _audioModeForVideo
                                  ? 'ወደ ቪዲዮ ተመለስ (Back to video)'
                                  : 'ወደ ኦዲዮ ቀይር (Listen as audio — keeps playing when locked)',
                              style: GoogleFonts.notoSansEthiopic(color: Colors.white, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.skip_previous, color: Colors.white, size: 32),
                              onPressed: _index > 0 ? _previous : null,
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              icon: const Icon(Icons.skip_next, color: Colors.white, size: 32),
                              onPressed: _index < widget.playlist.length - 1 ? _next : null,
                            ),
                          ],
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildAudioUi() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.music_note_rounded, color: Colors.orange.shade300, size: 96),
        const SizedBox(height: 16),
        Text(
          _current.name,
          style: GoogleFonts.notoSansEthiopic(color: Colors.white, fontSize: 16),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        if (_audioPlayer != null)
          StreamBuilder<Duration>(
            stream: _audioPlayer!.positionStream,
            builder: (context, snapshot) {
              final position = snapshot.data ?? Duration.zero;
              final total = _audioPlayer!.duration ?? Duration.zero;
              final maxMs = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
              return Column(
                children: [
                  Slider(
                    value: position.inMilliseconds.toDouble().clamp(0, maxMs),
                    max: maxMs,
                    onChanged: (v) => _audioPlayer!.seek(Duration(milliseconds: v.round())),
                    activeColor: Colors.orange,
                  ),
                  StreamBuilder<PlayerState>(
                    stream: _audioPlayer!.playerStateStream,
                    builder: (context, playState) {
                      final playing = playState.data?.playing ?? false;
                      return IconButton(
                        iconSize: 56,
                        color: Colors.white,
                        icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_filled),
                        onPressed: () => playing ? _audioPlayer!.pause() : _audioPlayer!.play(),
                      );
                    },
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}