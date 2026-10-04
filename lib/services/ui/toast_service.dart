import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ToastService {
  static final ToastService instance = ToastService._();
  ToastService._();

  DateTime? _lastShowTime;
  String? _lastMessage;

  void show(BuildContext context, String message, {bool isError = false}) {
    final now = DateTime.now();
    // Debounce exact same messages within 2 seconds
    if (_lastMessage == message && _lastShowTime != null) {
      if (now.difference(_lastShowTime!).inSeconds < 2) return;
    }
    
    _lastMessage = message;
    _lastShowTime = now;

    // Clear current snackbars to prevent overlapping
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.outfit(
            color: isError ? Colors.white : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF1E1E2C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
