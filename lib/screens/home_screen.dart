import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'video_download_screen.dart';
import 'settings_screen.dart';
import 'about_screen.dart';
import 'downloads_library_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade50,
              Colors.white,
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Utility App',
                          style: GoogleFonts.notoSansEthiopic(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo.shade800,
                          ),
                        ),
                        Text(
                          'እንኳን ደህና መጡ',
                          style: GoogleFonts.notoSansEthiopic(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildHeaderButton(context, Icons.video_library_rounded, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const DownloadsLibraryScreen()));
                        }),
                        const SizedBox(width: 8),
                        _buildHeaderButton(context, Icons.info_outline, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
                        }),
                        const SizedBox(width: 8),
                        _buildHeaderButton(context, Icons.settings, () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                        }),
                      ],
                    ),
                  ],
                ),
              ),
              // Downloading videos is now the app's only main feature —
              // water/electric billing has been removed.
              const Expanded(child: VideoDownloadScreen()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderButton(BuildContext context, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.indigo.shade400, size: 22),
      ),
    );
  }
}