import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Copies the photo into the app's own folder and returns its path.
Future<String> savePhoto(XFile shot, String sessionId) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
  await dir.create(recursive: true);
  final path = '${dir.path}/${sessionId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
  await File(shot.path).copy(path);
  return path;
}

void deletePhoto(String? path) {
  if (path == null || path.startsWith('data:')) return;
  try {
    File(path).deleteSync();
  } catch (_) {}
}

Widget photoImage(String path, {double? width, double? height, BoxFit? fit, ImageErrorWidgetBuilder? errorBuilder}) {
  if (path.startsWith('data:')) {
    return Image.memory(base64Decode(path.substring(path.indexOf(',') + 1)),
        width: width, height: height, fit: fit, errorBuilder: errorBuilder);
  }
  return Image.file(File(path), width: width, height: height, fit: fit, errorBuilder: errorBuilder);
}
