import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../services/download_service.dart';
import '../services/permission_service.dart';
import 'media_player_screen.dart';

class DownloadsLibraryScreen extends StatefulWidget {
  const DownloadsLibraryScreen({super.key});

  @override
  State<DownloadsLibraryScreen> createState() => _DownloadsLibraryScreenState();
}

class _DownloadsLibraryScreenState extends State<DownloadsLibraryScreen> {
  final _downloadService = DownloadService();
  final _permissionService = PermissionService();
  List<DownloadedFile> _files = [];
  bool _loading = true;
  bool _importing = false;
  bool _clearingCache = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final files = await _downloadService.listDownloadedFiles();
      if (!mounted) return;
      setState(() {
        _files = files;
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

  Future<void> _importFile() async {
    setState(() => _importing = true);
    try {
      final granted = await _permissionService.ensureStoragePermission();
      if (!granted) {
        throw Exception('የፋይል መዳረሻ ፈቃድ ያስፈልጋል (Storage permission is required to import files)');
      }

      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['mp4', 'mov', 'mkv', 'webm', 'mp3', 'm4a', 'aac', 'wav', 'ogg'],
      );
      final pickedPath = result?.path;
      if (pickedPath == null) {
        setState(() => _importing = false);
        return;
      }

      await _downloadService.importLocalFile(pickedPath);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ገብቷል (Imported)', style: GoogleFonts.notoSansEthiopic()), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _clearCache() async {
    setState(() => _clearingCache = true);
    try {
      await _downloadService.clearCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('መሸጎጫው ጸድቷል — የወረዱ ፋይሎችዎ አልተነኩም (Cache cleared — your downloads are untouched)',
              style: GoogleFonts.notoSansEthiopic()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _clearingCache = false);
    }
  }

  Future<void> _rename(DownloadedFile file) async {
    final controller = TextEditingController(text: file.name);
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
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ተወው (Cancel)')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('አስቀምጥ (Save)'),
          ),
        ],
      ),
    );

    if (newName == null || newName.isEmpty || !mounted) return;

    try {
      await _downloadService.renameFile(file.path, newName);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _delete(DownloadedFile file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('ማጥፋት? (Delete?)', style: GoogleFonts.notoSansEthiopic()),
        content: Text('${file.name}\n\nይህ እርምጃ መመለስ አይቻልም (This cannot be undone)'),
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
      await _downloadService.deleteFile(file.path);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _play(int index) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MediaPlayerScreen(playlist: _files, initialIndex: index)),
    );
    // MediaPlayerScreen pops with `true` if the file was deleted from inside the player.
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.red.shade600,
        foregroundColor: Colors.white,
        title: Text('የወረዱ ፋይሎች', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: _clearingCache
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.cleaning_services_outlined),
            tooltip: 'መሸጎጫ አጽዳ (Clear cache)',
            onPressed: _clearingCache ? null : _clearCache,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing ? null : _importFile,
        backgroundColor: Colors.red.shade600,
        icon: _importing
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.add),
        label: Text('አስገባ (Import)', style: GoogleFonts.notoSansEthiopic(color: Colors.white)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline, color: Colors.red.shade300, size: 48),
                              const SizedBox(height: 12),
                              Text(_loadError!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)),
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh),
                                label: Text('እንደገና ሞክር (Retry)', style: GoogleFonts.notoSansEthiopic()),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : _files.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.video_library_outlined, size: 64, color: Colors.grey.shade300),
                                  const SizedBox(height: 12),
                                  Text(
                                    'እስካሁን ምንም ያልወረደ ፋይል የለም\n(Nothing downloaded yet)',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.notoSansEthiopic(color: Colors.grey.shade500),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 80, top: 8),
                        itemCount: _files.length,
                        itemBuilder: (context, index) {
                          final file = _files[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: ListTile(
                              leading: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: file.isAudio ? Colors.orange.shade50 : Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  file.isAudio ? Icons.music_note_rounded : Icons.play_circle_fill_rounded,
                                  color: file.isAudio ? Colors.orange.shade600 : Colors.red.shade600,
                                ),
                              ),
                              title: Text(
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${file.sizeLabel} • ${DateFormat.yMMMd().add_jm().format(file.modified)}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'play') _play(index);
                                  if (value == 'rename') _rename(file);
                                  if (value == 'delete') _delete(file);
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'play',
                                    child: Row(children: [
                                      Icon(Icons.play_arrow, size: 18),
                                      SizedBox(width: 8),
                                      Text('አጫውት (Play)'),
                                    ]),
                                  ),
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
                              onTap: () => _play(index),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
