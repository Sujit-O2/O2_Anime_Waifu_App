import 'dart:io';

import 'package:flutter/material.dart';

/// Renders a custom persona avatar in remote, local, then bundled order.
class CustomPersonaAvatar extends StatelessWidget {
  const CustomPersonaAvatar({
    super.key,
    required this.placeholderAsset,
    this.avatarUrl,
    this.avatarPath,
    this.width = 64,
    this.height = 64,
    this.fit = BoxFit.cover,
  });

  final String? avatarUrl;
  final String? avatarPath;
  final String placeholderAsset;
  final double width;
  final double height;
  final BoxFit fit;

  bool get _hasHttpsUrl {
    final value = avatarUrl?.trim();
    if (value == null || value.isEmpty) return false;
    return Uri.tryParse(value)?.scheme == 'https';
  }

  @override
  Widget build(BuildContext context) {
    if (_hasHttpsUrl) {
      return Image.network(
        avatarUrl!.trim(),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _localOrPlaceholder(),
      );
    }
    return _localOrPlaceholder();
  }

  Widget _localOrPlaceholder() {
    final path = avatarPath?.trim();
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('assets/')) {
        return Image.asset(
          path,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: _onImageError,
        );
      }
      return Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: _onImageError,
      );
    }
    return _placeholder();
  }

  Widget _onImageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) => _placeholder();

  Widget _placeholder() => Image.asset(
    placeholderAsset,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (context, error, stackTrace) => SizedBox(
      width: width,
      height: height,
      child: const ColoredBox(
        color: Color(0x223F3F3F),
        child: Icon(Icons.person, color: Colors.white54),
      ),
    ),
  );
}
