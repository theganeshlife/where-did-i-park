import 'package:flutter/material.dart';

import '../photos/photos.dart';

class PhotoViewer extends StatelessWidget {
  const PhotoViewer({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.92),
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                maxScale: 5,
                child: Hero(tag: path, child: photoImage(path)),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                tooltip: 'Close',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
