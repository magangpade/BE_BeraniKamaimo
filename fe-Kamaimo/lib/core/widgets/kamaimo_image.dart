import 'package:flutter/material.dart';
import '../config/env.dart';

/// Widget cerdas untuk menampilkan gambar:
/// 1. Jika URL penuh (`http://...` atau `https://...`) -> Image.network
/// 2. Jika path asset lokal (`assets/...`) -> Image.asset
/// 3. Jika path upload backend (`/uploads/...` atau `xxx.webp`):
///    - Coba muat langsung dari bundle asset lokal `assets/images/uploads/` (instant, offline & zero delay)
///    - Jika belum ada di bundle lokal -> muat dari server HTTP `${Env.serverBaseUrl}/uploads/...`
/// 4. Fallback jika gagal -> `fallbackAsset` tanpa crash.
class KamaimoImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final String fallbackAsset;
  final Widget? errorWidget;

  const KamaimoImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallbackAsset = 'assets/images/destinasi/card_togean.png',
    this.errorWidget,
  });

  Widget _fallback() =>
      errorWidget ??
      Image.asset(fallbackAsset, fit: fit, width: width, height: height);

  String _cleanPath(String input) {
    var raw = input.trim();
    if (raw.startsWith('[')) {
      final match = RegExp(r'"([^"]+)"').firstMatch(raw);
      if (match != null && match.group(1) != null) {
        raw = match.group(1)!.trim();
      }
    } else if (raw.contains(',') && !raw.startsWith('data:')) {
      raw = raw.split(',').first.trim();
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final raw = _cleanPath(path ?? '');
    if (raw.isEmpty) {
      return _fallback();
    }

    if (raw.startsWith('assets/')) {
      return Image.asset(
        raw,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (raw.startsWith('/uploads_renamed/') || raw.startsWith('uploads_renamed/')) {
      final rel = raw.startsWith('/') ? raw : '/$raw';
      return Image.network(
        '${Env.serverBaseUrl}$rel',
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    String cleanFilename = raw;
    if (cleanFilename.startsWith('/uploads/')) {
      cleanFilename = cleanFilename.substring(9);
    } else if (cleanFilename.startsWith('uploads/')) {
      cleanFilename = cleanFilename.substring(8);
    } else if (cleanFilename.startsWith('/')) {
      cleanFilename = cleanFilename.substring(1);
    }

    final localAssetPath = 'assets/images/uploads/$cleanFilename';

    return Image.asset(
      localAssetPath,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (_, _, _) {
        final netUrl = '${Env.serverBaseUrl}/uploads/$cleanFilename';
        return Image.network(
          netUrl,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, _, _) => _fallback(),
        );
      },
    );
  }
}
