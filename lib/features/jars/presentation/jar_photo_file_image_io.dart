import 'dart:io';

import 'package:flutter/material.dart';

/// Builds a memory-bounded [Image.file] widget on IO platforms.
Widget buildLocalJarFileImage({
  required String absolutePath,
  required double height,
  required WidgetBuilder errorFallback,
}) {
  return Image.file(
    File(absolutePath),
    width: double.infinity,
    height: height,
    fit: BoxFit.cover,
    cacheWidth: 720,
    filterQuality: FilterQuality.medium,
    errorBuilder: (context, _, _) => errorFallback(context),
  );
}
