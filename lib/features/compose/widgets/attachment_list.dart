// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../../../data/models/message_attachment.dart';
import '../../../l10n/app_localizations.dart';

/// Files attached to the message, with a warning once they get large.
class AttachmentList extends StatelessWidget {
  const AttachmentList({
    required this.attachments,
    required this.warnAboveBytes,
    required this.onAddFiles,
    required this.onAddInlineImage,
    required this.onRemove,
    this.allowInlineImages = true,
    super.key,
  });

  final List<MessageAttachment> attachments;
  final int warnAboveBytes;
  final VoidCallback onAddFiles;
  final VoidCallback onAddInlineImage;
  final ValueChanged<MessageAttachment> onRemove;
  final bool allowInlineImages;

  int get _totalBytes =>
      attachments.fold<int>(0, (sum, a) => sum + a.sizeBytes);

  bool get _isLarge => _totalBytes > warnAboveBytes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.attach_file, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.attachmentsLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (attachments.isNotEmpty)
                  Text(
                    formatBytes(_totalBytes),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _isLarge ? scheme.error : scheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            for (final attachment in attachments)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: scheme.secondaryContainer,
                  child: Icon(
                    _iconFor(attachment.mimeType),
                    size: 18,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                title: Text(
                  attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${attachment.readableSize} · ${attachment.mimeType}'
                  '${attachment.isInline ? ' · ${l10n.inlineBadge}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: l10n.remove,
                  onPressed: () => onRemove(attachment),
                ),
              ),

            if (_isLarge)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber,
                      size: 20,
                      color: scheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.largeAttachmentsWarning(
                          formatBytes(_totalBytes),
                          formatBytes(warnAboveBytes),
                        ),
                        style: TextStyle(color: scheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),

            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: onAddFiles,
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: Text(l10n.attachFiles),
                ),
                if (allowInlineImages)
                  OutlinedButton.icon(
                    onPressed: onAddInlineImage,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(l10n.insertImage),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String mimeType) {
    if (mimeType.startsWith('image/')) return Icons.image_outlined;
    if (mimeType.startsWith('video/')) return Icons.movie_outlined;
    if (mimeType.startsWith('audio/')) return Icons.audiotrack_outlined;
    if (mimeType.startsWith('text/')) return Icons.description_outlined;
    if (mimeType.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (mimeType.contains('zip') || mimeType.contains('compressed')) {
      return Icons.folder_zip_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }
}
