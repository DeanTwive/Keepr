import 'package:flutter/material.dart';

import '../../../core/utils/jar_photo_storage.dart';
import 'jar_photo_file_image.dart';

/// Renders a Keep Jar's local cover photo with graceful missing-file fallback.
///
/// Resolves relative paths from app-private storage once per [photoPath] change
/// and caps decoded width via `cacheWidth` to keep scrolling smooth at 60/120fps.
class JarCoverImage extends StatefulWidget {
  const JarCoverImage({
    super.key,
    required this.photoPath,
    required this.height,
    required this.fallbackIcon,
    required this.accent,
    required this.containerColor,
    this.borderRadius = BorderRadius.zero,
    this.collapseWhenMissing = false,
  });

  final String? photoPath;
  final double height;
  final IconData fallbackIcon;
  final Color accent;
  final Color containerColor;
  final BorderRadius borderRadius;
  final bool collapseWhenMissing;

  @override
  State<JarCoverImage> createState() => _JarCoverImageState();
}

class _JarCoverImageState extends State<JarCoverImage> {
  Future<String?>? _resolvedFuture;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant JarCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath) {
      _resolve();
    }
  }

  void _resolve() {
    final path = widget.photoPath;
    if (path == null || path.trim().isEmpty || !JarPhotoStorage.isSupported) {
      _resolvedFuture = null;
    } else {
      _resolvedFuture = JarPhotoStorage.resolveExistingAbsolutePath(path);
    }
  }

  Widget _buildFallback(BuildContext context) {
    if (widget.collapseWhenMissing) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      height: widget.height,
      color: widget.containerColor,
      alignment: Alignment.center,
      child: Icon(widget.fallbackIcon, size: 32, color: widget.accent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final future = _resolvedFuture;
    if (future == null) {
      return _buildFallback(context);
    }

    return FutureBuilder<String?>(
      future: future,
      builder: (context, snapshot) {
        final absPath = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting) {
          if (widget.collapseWhenMissing) {
            return const SizedBox.shrink();
          }
          return ClipRRect(
            borderRadius: widget.borderRadius,
            child: Container(
              width: double.infinity,
              height: widget.height,
              color: widget.containerColor,
            ),
          );
        }
        if (absPath == null) {
          return ClipRRect(
            borderRadius: widget.borderRadius,
            child: _buildFallback(context),
          );
        }

        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: SizedBox(
            width: double.infinity,
            height: widget.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                buildLocalJarFileImage(
                  absolutePath: absPath,
                  height: widget.height,
                  errorFallback: _buildFallback,
                ),
                // Gentle bottom gradient scrim for visual softness
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.55, 1.0],
                        colors: [Colors.transparent, Colors.black26],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
