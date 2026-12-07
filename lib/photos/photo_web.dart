import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

/// In the browser the photo is kept inside the saved spot as a data URI.
Future<String> savePhoto(XFile shot, String sessionId) async {
  final bytes = await shot.readAsBytes();
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

void deletePhoto(String? path) {}

Widget photoImage(String path, {double? width, double? height, BoxFit? fit, ImageErrorWidgetBuilder? errorBuilder}) {
  if (path.startsWith('data:')) {
    return Image.memory(base64Decode(path.substring(path.indexOf(',') + 1)),
        width: width, height: height, fit: fit, errorBuilder: errorBuilder);
  }
  return Image.network(path, width: width, height: height, fit: fit, errorBuilder: errorBuilder);
}
