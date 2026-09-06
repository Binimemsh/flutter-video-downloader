import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/download_service.dart';
import '../services/permission_service.dart';

/// App settings: permission status and cache management. (The old
/// electric/water tariff editor has been removed along with those features.)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _downloadService = DownloadService();
  final _permissionService = PermissionService();

  bool _permissionGranted = false;
  bool _loadingPermission = true;
  int _cacheBytes = 0;
  bool _loadingCache = true;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await Future.wait([_refreshPermission(), _refreshCacheSize()]);
  }

  Future<void> _refreshPermission() async {
    setState(() => _loadingPermission = true);
    try {
      final granted = await _permissionService.isStoragePermissionGranted();
      if (!mounted) return;
      setState(() {
        _permissionGranted = granted;
        _loadingPermission = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPermission = false);
    }
  }

  Future<void> _refreshCacheSize() async {
    setState(() => _loadingCache = true);
    try {
      final bytes = await _downloadService.getCacheSizeBytes();
      if (!mounted) return;
      setState(() {
        _cacheBytes = bytes;
        _loadingCache = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCache = false);
    }
  }

  Future<void> _requestPermission() async {
    try {
      await _permissionService.ensureStoragePermission();
    } catch (_) {
      // ensureStoragePermission is designed to never throw — this is just a safety net.
    } finally {
      await _refreshPermission();
    }
  }

  Future<void> _clearCache() async {
    setState(() => _clearing = true);
    try {
      await _downloadService.clearCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('መሸጎጫው ጸድቷል (Cache cleared)', style: GoogleFonts.notoSansEthiopic()),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _clearing = false);
      await _refreshCacheSize();
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('ቅንብሮች (Settings)', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ፈቃዶች (Permissions)', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _loadingPermission
                              ? Icons.hourglass_empty
                              : (_permissionGranted ? Icons.check_circle : Icons.error),
                          color: _loadingPermission ? Colors.grey : (_permissionGranted ? Colors.green : Colors.red),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _loadingPermission
                                ? 'በማጣራት ላይ... (Checking...)'
                                : (_permissionGranted
                                    ? 'የማከማቻ ፈቃድ ተሰጥቷል (Storage access granted)'
                                    : 'የማከማቻ ፈቃድ አልተሰጠም (Storage access not granted)'),
                            style: GoogleFonts.notoSansEthiopic(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    if (!_loadingPermission && !_permissionGranted) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(onPressed: _requestPermission, child: Text('ፍቀድ (Grant)', style: GoogleFonts.notoSansEthiopic())),
                          TextButton(
                            onPressed: _permissionService.openSettings,
                            child: Text('ቅንብሮች ክፈት (Open Settings)', style: GoogleFonts.notoSansEthiopic()),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('መሸጎጫ (Cache)', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      _loadingCache ? 'በማስላት ላይ... (Calculating...)' : 'የመሸጎጫ መጠን: ${_formatBytes(_cacheBytes)}',
                      style: GoogleFonts.notoSansEthiopic(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _clearing ? null : _clearCache,
                        icon: _clearing
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.cleaning_services),
                        label: Text('መሸጎጫ አጽዳ (Clear Cache)', style: GoogleFonts.notoSansEthiopic()),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ይህ ያወረዷቸውን ፋይሎች አያጠፋም — ጊዜያዊ ፋይሎችን ብቻ ነው የሚያጸዳው\n'
                      '(This does not delete your downloaded files — only temporary/cache data)',
                      style: GoogleFonts.notoSansEthiopic(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}