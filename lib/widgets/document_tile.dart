import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../utils/text_utils.dart';

class DocumentTile extends StatelessWidget {
  const DocumentTile({super.key, required this.attachment, this.leading, this.onTap, this.onRemove});

  final Attachment attachment;
  final Widget? leading;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = _styleFor(attachment.extension);
    final type = attachment.extension.isEmpty ? s.file : attachment.extension.toUpperCase();
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 40,
                child: leading ??
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: style.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(style.icon, color: style.color, size: 22),
                    ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.originalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$type · ${s.digits(formatBytes(attachment.sizeBytes))}',
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (onRemove == null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
                  child: Icon(Icons.open_in_new, size: 18, color: scheme.onSurfaceVariant),
                )
              else
                IconButton(
                  tooltip: s.remove,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: onRemove,
                ),
            ],
          ),
        ),
      ),
    );
  }

  static ({IconData icon, Color color}) _styleFor(String extension) => switch (extension) {
        'pdf' => (icon: Icons.picture_as_pdf, color: const Color(0xFFE53935)),
        'doc' || 'docx' || 'rtf' || 'odt' => (icon: Icons.description, color: const Color(0xFF1E88E5)),
        'xls' || 'xlsx' || 'csv' || 'ods' => (icon: Icons.table_chart, color: const Color(0xFF43A047)),
        'ppt' || 'pptx' || 'odp' => (icon: Icons.slideshow, color: const Color(0xFFFB8C00)),
        'txt' || 'md' => (icon: Icons.text_snippet, color: const Color(0xFF757575)),
        'zip' || 'rar' || '7z' => (icon: Icons.archive, color: const Color(0xFF8E24AA)),
        _ => (icon: Icons.insert_drive_file, color: const Color(0xFF546E7A)),
      };
}
