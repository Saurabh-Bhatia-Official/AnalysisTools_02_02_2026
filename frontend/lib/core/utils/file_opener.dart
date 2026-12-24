import 'dart:io';

import 'package:flutter/foundation.dart';

/// Opens a local file using the operating system's native document viewer.
Future<bool> openLocalFileInViewer(String? filePath) async {
  if (kIsWeb || filePath == null || filePath.trim().isEmpty) return false;
  final file = File(filePath);
  if (!file.existsSync()) return false;
  try {
    if (Platform.isWindows) {
      await Process.start('cmd', ['/c', 'start', '', filePath]);
      return true;
    }
    if (Platform.isMacOS) {
      await Process.start('open', [filePath]);
      return true;
    }
    if (Platform.isLinux) {
      await Process.start('xdg-open', [filePath]);
      return true;
    }
  } catch (_) {
    return false;
  }
  return false;
}
