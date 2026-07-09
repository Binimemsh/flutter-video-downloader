import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Header with glass-morphism effect
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.indigo.shade600,
                    Colors.purple.shade600,
                    Colors.deepPurple.shade800,
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(50),
                  bottomRight: Radius.circular(50),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      // Profile Image with modern design
                      Stack(
                        children: [
                          // Outer glowing ring
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.4),
                                  Colors.white.withOpacity(0.1),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.2),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                          ),
                          // Profile image with border — falls back to
                          // initials if assets/profile.jpg isn't bundled,
                          // instead of crashing the screen.
                          Container(
                            width: 130,
                            height: 130,
                            margin: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 25,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/profile.jpg',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.blue.shade300, Colors.indigo.shade600],
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'BE',
                                    style: GoogleFonts.notoSansEthiopic(
                                      fontSize: 42,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Status badge
                          Positioned(
                            bottom: 5,
                            right: 5,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.green.shade400,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withOpacity(0.4),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      )
                          .animate()
                          .scale(delay: 200.ms, duration: 600.ms)
                          .fadeIn()
                          .then()
                          .shimmer(duration: 1500.ms),

                      const SizedBox(height: 24),

                      // Name with gradient text
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Colors.white, Colors.white70],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: Text(
                          'Biniam Emshaw',
                          style: GoogleFonts.notoSansEthiopic(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),

                      const SizedBox(height: 8),

                      // Title with glass effect
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.25),
                              Colors.white.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.code_rounded,
                              color: Colors.white.withOpacity(0.8),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Software Developer',
                              style: GoogleFonts.notoSansEthiopic(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 600.ms),

                      const SizedBox(height: 12),

                      // Social badges - clickable
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildSocialBadge(
                            Icons.email_rounded,
                            () => _launchEmail(context, 'biniamemshaw84@gmail.com'),
                          ),
                          const SizedBox(width: 12),
                          _buildSocialBadge(
                            Icons.phone_rounded,
                            () => _launchPhone(context, '+251951280403'),
                          ),
                          const SizedBox(width: 12),
                          _buildSocialBadge(
                            Icons.language_rounded,
                            () => _launchURL(context, 'https://myportfolio-frontend.vercel.app'),
                          ),
                          const SizedBox(width: 12),
                          _buildSocialBadge(
                            Icons.code_rounded,
                            () => _launchURL(context, 'https://github.com/biniamemshaw'),
                          ),
                        ],
                      ).animate().fadeIn(delay: 800.ms),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Stats cards row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      '3+',
                      'Projects',
                      Icons.folder_open_rounded,
                      Colors.purple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      '2+',
                      'Apps',
                      Icons.apps_rounded,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      '4.8',
                      'Rating',
                      Icons.star_rounded,
                      Colors.amber,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.2),

            const SizedBox(height: 24),

            // App Info Card
            _buildModernInfoCard(
              icon: Icons.apps,
              title: 'Utility App',
              subtitle: 'የኢትዮጵያ መገልገያ መተግበሪያ',
              description: 'Version 1.0.0',
              color: Colors.blue,
              gradientColors: [Colors.blue.shade400, Colors.indigo.shade400],
            ).animate().fadeIn(delay: 1000.ms).slideX(begin: -0.1),

            const SizedBox(height: 12),

            // Features Card
            _buildModernInfoCard(
              icon: Icons.star,
              title: 'የመተግበሪያው አገልግሎቶች',
              subtitle: 'App Features',
              description:
                  '🎬 ቪዲዮ ማውረድ (YouTube)\n⚡ የኤሌክትሪክ ሂሳብ ማስላት\n💧 የውሃ ሂሳብ ማስላት\n⚙️ ታሪፍ ማስተካከል',
              color: Colors.amber,
              gradientColors: [Colors.amber.shade400, Colors.orange.shade400],
            ).animate().fadeIn(delay: 1100.ms).slideX(begin: -0.1),

            const SizedBox(height: 12),

            // Contact Card - with clickable links
            _buildContactCard(context).animate().fadeIn(delay: 1200.ms).slideX(begin: -0.1),

            const SizedBox(height: 12),

            // Skills Card with chips
            _buildModernInfoCard(
              icon: Icons.code,
              title: 'Skills',
              subtitle: 'Technologies',
              description: '💻 Flutter & Dart • Spring Boot • Django\n🔧 Android Development\n🎨 UI/UX Design',
              color: Colors.purple,
              gradientColors: [Colors.purple.shade400, Colors.pink.shade400],
            ).animate().fadeIn(delay: 1300.ms).slideX(begin: -0.1),

            const SizedBox(height: 12),

            // Thank You Card with animation
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.orange.shade400,
                    Colors.red.shade400,
                    Colors.purple.shade400,
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(30),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'አመሰግናለሁ!',
                    style: GoogleFonts.notoSansEthiopic(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Thank you for using this app',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.notoSansEthiopic(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'በመጠቀማችሁ አመሰግናለሁ',
                      style: GoogleFonts.notoSansEthiopic(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(delay: 1400.ms)
                .slideY(begin: 0.3)
                .then()
                .shimmer(duration: 2000.ms, delay: 1500.ms),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialBadge(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white.withOpacity(0.9),
          size: 18,
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required List<Color> gradientColors,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon with gradient background
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradientColors,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: gradientColors.first.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.notoSansEthiopic(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon with gradient background
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.green, Colors.teal],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.contact_mail, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'የእውቂያ መረጃ',
                        style: GoogleFonts.notoSansEthiopic(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        'Contact Information',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Clickable Email
                      _buildContactItem(
                        icon: Icons.email_rounded,
                        text: 'biniamemshaw84@gmail.com',
                        onTap: () => _launchEmail(context, 'biniamemshaw84@gmail.com'),
                      ),
                      const SizedBox(height: 8),
                      // Clickable Phone
                      _buildContactItem(
                        icon: Icons.phone_rounded,
                        text: '+251 951280403',
                        onTap: () => _launchPhone(context, '+251951280403'),
                      ),
                      const SizedBox(height: 8),
                      // Clickable Website
                      _buildContactItem(
                        icon: Icons.language_rounded,
                        text: 'myportfolio-frontend.vercel.app',
                        onTap: () => _launchURL(context, 'https://myportfolio-frontend.vercel.app'),
                      ),
                      const SizedBox(height: 8),
                      // Clickable GitHub
                      _buildContactItem(
                        icon: Icons.code_rounded,
                        text: 'github.com/biniamemshaw',
                        onTap: () => _launchURL(context, 'https://github.com/biniamemshaw'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.blue.shade700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            Icon(
              Icons.open_in_new,
              size: 14,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  // Launch functions with context for snackbar. Each guards with
  // context.mounted after the await, since canLaunchUrl/launchUrl are async
  // and the screen could be popped before they resolve (e.g. fast back-tap).
  void _launchEmail(BuildContext context, String email) async {
    final Uri emailUri = Uri(scheme: 'mailto', path: email);
    try {
      final can = await canLaunchUrl(emailUri);
      if (!context.mounted) return;
      if (can) {
        await launchUrl(emailUri);
      } else {
        _showErrorSnackBar(context, 'Could not launch email');
      }
    } catch (e) {
      if (!context.mounted) return;
      _showErrorSnackBar(context, 'Could not launch email');
    }
  }

  void _launchPhone(BuildContext context, String phone) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phone);
    try {
      final can = await canLaunchUrl(phoneUri);
      if (!context.mounted) return;
      if (can) {
        await launchUrl(phoneUri);
      } else {
        _showErrorSnackBar(context, 'Could not launch phone');
      }
    } catch (e) {
      if (!context.mounted) return;
      _showErrorSnackBar(context, 'Could not launch phone');
    }
  }

  void _launchURL(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);
    try {
      final can = await canLaunchUrl(uri);
      if (!context.mounted) return;
      if (can) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showErrorSnackBar(context, 'Could not launch URL');
      }
    } catch (e) {
      if (!context.mounted) return;
      _showErrorSnackBar(context, 'Could not launch URL');
    }
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}