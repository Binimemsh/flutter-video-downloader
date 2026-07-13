import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/download_service.dart';

class MediaPlayerScreen extends StatefulWidget {
  final List<DownloadedFile> playlist;
  final int initialIndex;

  const MediaPlayerScreen({super.key, required this.playlist, this.initialIndex = 0});

  /// Convenience constructor for playing one file with no playlist context
  /// (e.g. right after a single download finishes).
  MediaPlayerScreen.single({super.key, required DownloadedFile file})
      : playlist = [file],
        initialIndex = 0;

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  final _downloadService = DownloadService();

  late int _currentIndex;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = true;
  String? _error;
  bool _audioOnlyMode = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  double _playbackSpeed = 1.0;

  double _brightness = 0.5;
  bool _showBrightnessSlider = false;

  DownloadedFile get _currentFile => widget.playlist[_currentIndex];
  bool get _hasPrevious => _currentIndex > 0;
  bool get _hasNext => _currentIndex < widget.playlist.length - 1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _initBrightness();
    _loadCurrent();
  }

  Future<void> _initBrightness() async {
    try {
      final b = await ScreenBrightness().current;
      if (mounted) setState(() => _brightness = b);
    } catch (_) {
      // Not all devices/emulators support reading brightness — harmless.
    }
  }

  Future<void> _loadCurrent() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    await _disposeControllers();

    try {
      final controller = VideoPlayerController.file(File(_currentFile.path));
      await controller.initialize();
      if (!mounted) return;

      controller.addListener(_onControllerUpdate);
      await controller.setPlaybackSpeed(_playbackSpeed);

      _videoController = controller;
      _duration = controller.value.duration;

      _chewieController = ChewieController(
        videoPlayerController: controller,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        // Keep the screen on while watching video — without this, the OS's
        // normal screen-timeout kicks in mid-playback and can stop/detach
        // the video surface, which looked like "the video turns off".
        allowedScreenSleep: false,
        playbackSpeeds: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0],
        materialProgressColors: ChewieProgressColors(
          playedColor: Colors.red.shade600,
          handleColor: Colors.red.shade600,
          bufferedColor: Colors.red.shade100,
          backgroundColor: Colors.grey.shade300,
        ),
      );

      setState(() {
        _audioOnlyMode = _currentFile.isAudio;
        _loading = false;
      });
      _updateWakelock();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'ፋይሉን ማጫወት አልተቻለም (Could not play this file): $e';
      });
    }
  }

  void _onControllerUpdate() {
    final controller = _videoController;
    if (controller == null || !mounted) return;
    setState(() {
      _position = controller.value.position;
      _duration = controller.value.duration;
      _isPlaying = controller.value.isPlaying;
    });
  }

  Future<void> _disposeControllers() async {
    _videoController?.removeListener(_onControllerUpdate);
    _chewieController?.dispose();
    await _videoController?.dispose();
    _chewieController = null;
    _videoController = null;
  }

  void _playNext() {
    if (!_hasNext) return;
    setState(() => _currentIndex++);
    _loadCurrent();
  }

  void _playPrevious() {
    if (!_hasPrevious) return;
    setState(() => _currentIndex--);
    _loadCurrent();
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

  Future<void> _setSpeed(double speed) async {
    await _videoController?.setPlaybackSpeed(speed);
    if (mounted) setState(() => _playbackSpeed = speed);
  }

  Future<void> _setBrightness(double value) async {
    setState(() => _brightness = value);
    try {
      await ScreenBrightness().setScreenBrightness(value);
    } catch (_) {}
  }

  Future<void> _rename() async {
    final controller = TextEditingController(text: _currentFile.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('ስም ቀይር (Rename)', style: GoogleFonts.notoSansEthiopic()),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ተወው (Cancel)'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('አስቀምጥ (Save)'),
          ),
        ],
      ),
    );

    if (newName == null || newName.isEmpty || !mounted) return;

    try {
      final newPath = await _downloadService.renameFile(_currentFile.path, newName);
      if (!mounted) return;
      setState(() {
        widget.playlist[_currentIndex] = DownloadedFile(
          path: newPath,
          name: newPath.split('/').last,
          sizeBytes: _currentFile.sizeBytes,
          modified: _currentFile.modified,
          isAudio: _currentFile.isAudio,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ስም ተቀይሯል (Renamed)'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('ማጥፋት? (Delete?)', style: GoogleFonts.notoSansEthiopic()),
        content: Text('${_currentFile.name}\n\nይህ እርምጃ መመለስ አይቻልም (This cannot be undone)'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ተወው (Cancel)'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('አጥፋ (Delete)'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _downloadService.deleteFile(_currentFile.path);
      if (!mounted) return;
      Navigator.pop(context, true); // tell the library screen to refresh
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  /// Video: keep the screen on so playback doesn't get interrupted by the
  /// OS timing out the display. Audio: explicitly release the wakelock so
  /// the screen is free to sleep normally (saving battery) while playback
  /// continues underneath — video_player doesn't stop just because the
  /// screen went dark, only if something forces the screen to stay pinned
  /// in a state that conflicts with normal sleep.
  void _updateWakelock() {
    if (_audioOnlyMode) {
      WakelockPlus.disable();
    } else {
      WakelockPlus.enable();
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
      backgroundColor: _audioOnlyMode ? Colors.grey.shade50 : Colors.black,
      appBar: AppBar(
        backgroundColor: _audioOnlyMode ? Colors.red.shade600 : Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          _currentFile.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.notoSansEthiopic(fontSize: 15),
        ),
        actions: _loading || _error != null
            ? null
            : [
                IconButton(
                  icon: Icon(_audioOnlyMode ? Icons.videocam_rounded : Icons.headphones_rounded),
                  tooltip: _audioOnlyMode ? 'ቪዲዮ አሳይ (Show video)' : 'እንደ ኦዲዮ አዳምጥ (Listen as audio)',
                  onPressed: _currentFile.isAudio
                      ? null
                      : () => setState(() {
                            _audioOnlyMode = !_audioOnlyMode;
                            _updateWakelock();
                          }),
                ),
                IconButton(
                  icon: const Icon(Icons.brightness_6_rounded),
                  tooltip: 'ብርሃን (Brightness)',
                  onPressed: () => setState(() => _showBrightnessSlider = !_showBrightnessSlider),
                ),
                PopupMenuButton<double>(
                  icon: const Icon(Icons.speed_rounded),
                  tooltip: 'ፍጥነት (Speed)',
                  onSelected: _setSpeed,
                  itemBuilder: (context) => [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                      .map((s) => PopupMenuItem(
                            value: s,
                            child: Text('${s}x${s == _playbackSpeed ? '  ✓' : ''}'),
                          ))
                      .toList(),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == 'rename') _rename();
                    if (value == 'delete') _delete();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'rename',
                      child: Row(children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('ስም ቀይር (Rename)'),
                      ]),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('አጥፋ (Delete)'),
                      ]),
                    ),
                  ],
                ),
              ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : Stack(
                  children: [
                    Center(
                      child: _audioOnlyMode
                          ? _buildAudioPlayer()
                          : AspectRatio(
                              aspectRatio: _videoController!.value.aspectRatio,
                              child: Chewie(controller: _chewieController!),
                            ),
                    ),
                    if (_showBrightnessSlider) _buildBrightnessOverlay(),
                    if (widget.playlist.length > 1 && !_audioOnlyMode) _buildVideoNavArrows(),
                  ],
                ),
    );
  }

  Widget _buildVideoNavArrows() {
    return Positioned(
      top: 8,
      left: 8,
      right: 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _hasPrevious ? _roundIconButton(Icons.skip_previous_rounded, _playPrevious) : const SizedBox(width: 40),
          _hasNext ? _roundIconButton(Icons.skip_next_rounded, _playNext) : const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _roundIconButton(IconData icon, VoidCallback onTap) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: Colors.black45,
      child: IconButton(icon: Icon(icon, color: Colors.white, size: 20), onPressed: onTap),
    );
  }

  Widget _buildError() {
    return Center(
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
    );
  }

  Widget _buildBrightnessOverlay() {
    return Positioned(
      right: 16,
      top: 16,
      bottom: 16,
      child: Container(
        width: 48,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            const Icon(Icons.brightness_high, color: Colors.white, size: 18),
            Expanded(
              child: RotatedBox(
                quarterTurns: 3,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(trackHeight: 3),
                  child: Slider(
                    value: _brightness.clamp(0.0, 1.0),
                    activeColor: Colors.white,
                    inactiveColor: Colors.white24,
                    onChanged: _setBrightness,
                  ),
                ),
              ),
            ),
            const Icon(Icons.brightness_low, color: Colors.white, size: 18),
          ],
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
            _currentFile.name,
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
              if (_hasPrevious)
                IconButton(iconSize: 32, icon: const Icon(Icons.skip_previous_rounded), onPressed: _playPrevious),
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.replay_10_rounded),
                onPressed: () {
                  final target = _position - const Duration(seconds: 10);
                  _videoController?.seekTo(target < Duration.zero ? Duration.zero : target);
                },
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(color: Colors.red.shade600, shape: BoxShape.circle),
                child: IconButton(
                  iconSize: 44,
                  color: Colors.white,
                  icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  onPressed: _togglePlayPause,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.forward_10_rounded),
                onPressed: () {
                  final target = _position + const Duration(seconds: 10);
                  _videoController?.seekTo(target > _duration ? _duration : target);
                },
              ),
              if (_hasNext)
                IconButton(iconSize: 32, icon: const Icon(Icons.skip_next_rounded), onPressed: _playNext),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    ScreenBrightness().resetScreenBrightness().catchError((_) {});
    _videoController?.removeListener(_onControllerUpdate);
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }
}