// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../data/models/message_attachment.dart';
import '../../../l10n/app_localizations.dart';
import 'cid_image_embed.dart';

/// The message body, in whichever mode the message is being written.
class RichBodyEditor extends StatelessWidget {
  const RichBodyEditor({
    required this.isHtml,
    required this.quillController,
    required this.plainController,
    required this.quillFocusNode,
    required this.onToggleMode,
    this.attachments = const [],
    super.key,
  });

  final bool isHtml;
  final QuillController quillController;
  final TextEditingController plainController;
  final FocusNode quillFocusNode;
  final List<MessageAttachment> attachments;
  final ValueChanged<bool> onToggleMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    final bodyFrame = BoxDecoration(
      color: scheme.surfaceContainerLow.withValues(alpha: 0.45),
      border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      borderRadius: BorderRadius.circular(12),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notes_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.messageLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.text_format, size: 16),
                      label: Text(l10n.richMode),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.notes, size: 16),
                      label: Text(l10n.plainMode),
                    ),
                  ],
                  selected: {isHtml},
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  onSelectionChanged: (selection) =>
                      onToggleMode(selection.first),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (isHtml) ...[
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: QuillSimpleToolbar(
                  controller: quillController,
                  config: const QuillSimpleToolbarConfig(
                    multiRowsDisplay: false,
                    showFontFamily: false,
                    showFontSize: false,
                    showBackgroundColorButton: false,
                    showColorButton: false,
                    showSearchButton: false,
                    showSubscript: false,
                    showSuperscript: false,
                    showIndent: false,
                    showAlignmentButtons: false,
                    showDirection: false,
                    showClearFormat: true,
                    showCodeBlock: true,
                    showInlineCode: true,
                    showQuote: true,
                    showLink: true,
                    showListBullets: true,
                    showListNumbers: true,
                    showListCheck: false,
                    showHeaderStyle: true,
                    showStrikeThrough: true,
                    showUnderLineButton: true,
                    showDividers: false,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(minHeight: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: bodyFrame,
                child: QuillEditor.basic(
                  controller: quillController,
                  focusNode: quillFocusNode,
                  config: QuillEditorConfig(
                    placeholder: l10n.writeMessageHint,
                    padding: EdgeInsets.zero,
                    expands: false,
                    autoFocus: false,
                    scrollable: false,
                    embedBuilders: [CidImageEmbedBuilder(attachments)],
                    unknownEmbedBuilder: const UnknownEmbedBuilder(),
                  ),
                ),
              ),
            ] else
              Container(
                constraints: const BoxConstraints(minHeight: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: bodyFrame,
                child: TextField(
                  controller: plainController,
                  decoration: InputDecoration(
                    filled: false,
                    hintText: l10n.writeMessageHint,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  keyboardType: TextInputType.multiline,
                  maxLines: null,
                  minLines: 9,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
