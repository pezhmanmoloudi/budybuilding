import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/file_storage.dart';

class MediaThumbnail extends StatelessWidget {
  const MediaThumbnail({super.key, required this.attachment, required this.storage, this.onTap});

  final Attachment attachment;
  final FileStorage storage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Material(
        color: attachment.isVideo ? const Color(0xFF1F2233) : scheme.surfaceContainerHighest,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (attachment.isVideo)
                const Icon(Icons.videocam_outlined, color: Colors.white38, size: 32)
              else
                Image.file(
                  storage.resolve(attachment.relPath),
                  fit: BoxFit.cover,
                  cacheWidth: 360,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
                ),
              if (attachment.isVideo)
                const Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 36)),
            ],
          ),
        ),
      ),
    );
  }
}
