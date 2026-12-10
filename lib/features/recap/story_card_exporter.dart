import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Captures a portrait [RepaintBoundary] representing the 9:16 LAFDA LAB Story
/// card at crisp `1080 × 1920` resolution and saves it on explicit user tap.
abstract final class StoryCardExporter {
  static const MethodChannel _channel = MethodChannel('lafda_lab/story_export');
  static const double targetWidthPx = 1080;

  /// Encodes [boundaryKey] into PNG bytes scaled cleanly toward [targetWidthPx].
  static Future<Uint8List?> capturePngBytes(GlobalKey boundaryKey) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary ||
        renderObject.size.width <= 0) {
      return null;
    }
    final pixelRatio = (targetWidthPx / renderObject.size.width).clamp(
      1.0,
      4.5,
    );
    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Saves encoded PNG [bytes] into `Pictures/LAFDA LAB/` on Android using the
  /// scoped MediaStore API (zero dangerous storage permissions on Android 10+).
  ///
  /// Returns the human-readable saved location, or `null` when unavailable on
  /// the current platform (in which case callers guide the user to Clean View).
  static Future<String?> savePngToGallery(Uint8List bytes) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    try {
      return await _channel.invokeMethod<String>('savePngToGallery', {
        'bytes': bytes,
        'fileName': 'lafda_lab_story_$stamp.png',
      });
    } on MissingPluginException {
      return null;
    }
  }
}
