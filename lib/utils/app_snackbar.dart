import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Every screen used to build its own `ScaffoldMessenger...showSnackBar(...)`
/// with slightly different styling. Centralizing it here means new screens
/// automatically match, and a future style tweak only happens in one place.
class AppSnackBar {
  AppSnackBar._();

  static void showError(BuildContext context, String message) {
    _show(context, message, backgroundColor: Colors.red);
  }

  static void showSuccess(BuildContext context, String message) {
    _show(context, message, backgroundColor: Colors.green);
  }

  static void _show(
    BuildContext context,
    String message, {
    required Color backgroundColor,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.notoSansEthiopic()),
        backgroundColor: backgroundColor,
      ),
    );
  }
}
