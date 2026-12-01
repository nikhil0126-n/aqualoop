// Loads the real Roboto / MaterialIcons fonts shipped with the Flutter SDK
// into widget tests.
//
// Without this, flutter_test falls back to a placeholder ("Ahem") font whose
// glyphs are perfect squares of `fontSize`, so a 14px character is 14px wide.
// That inflates every text block and produces false horizontal overflow
// failures which would never happen on a real device.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Walks up from the running Dart VM to the Flutter SDK root and returns
/// `bin/cache/artifacts/material_fonts`, or null when not found.
Directory? _materialFontDir() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate = Directory('${dir.path}${Platform.pathSeparator}bin'
        '${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts'
        '${Platform.pathSeparator}material_fonts');
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

Future<ByteData> _bytes(File file) async {
  final Uint8List data = await file.readAsBytes();
  return data.buffer.asByteData(data.offsetInBytes, data.lengthInBytes);
}

/// Awaits this in `setUpAll`, before any test runs.
Future<void> loadRealFonts() async {
  final fontDir = _materialFontDir();
  if (fontDir == null) return; // leave the placeholder font in place.

  String path(String fileName) =>
      '${fontDir.path}${Platform.pathSeparator}$fileName';

  // One loader per family so the faces register together.
  final roboto = FontLoader('Roboto');
  for (final fileName in const [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-italic.ttf',
    'roboto-light.ttf',
  ]) {
    final file = File(path(fileName));
    if (file.existsSync()) roboto.addFont(_bytes(file));
  }

  final icons = FontLoader('MaterialIcons');
  final iconFile = File(path('materialicons-regular.otf'));
  if (iconFile.existsSync()) icons.addFont(_bytes(iconFile));

  await roboto.load();
  await icons.load();
}
