import 'package:flutter/material.dart';

/// Fallback image builder on non-IO platforms (Web).
Widget buildLocalJarFileImage({
  required String absolutePath,
  required double height,
  required WidgetBuilder errorFallback,
}) {
  return Builder(builder: errorFallback);
}
