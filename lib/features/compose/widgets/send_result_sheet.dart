// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../smtp/send_service.dart';
import '../../common/protocol_widgets.dart';

/// Shows the outcome of a send attempt.
Future<void> showSendResultSheet({
  required BuildContext context,
  required SendOutcome outcome,
  required VoidCallback onDone,
  VoidCallback? onKeepInOutbox,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  isDismissible: false,
  enableDrag: false,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    maxChildSize: 0.95,
    builder: (context, controller) => _SendResultView(
      outcome: outcome,
      scrollController: controller,
      onDone: onDone,
      onKeepInOutbox: onKeepInOutbox,
    ),
  ),
);

class _SendResultView extends StatelessWidget {
  const _SendResultView({
    required this.outcome,
    required this.scrollController,
    required this.onDone,
    required this.onKeepInOutbox,
  });

  final SendOutcome outcome;
  final ScrollController scrollController;
  final VoidCallback onDone;
  final VoidCallback? onKeepInOutbox;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final failure = outcome.failure;
    final failureHint = failure == null ? null : l10n.smtpFailureHint(failure);

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Text(
          l10n.sendOutcomeHeadline(outcome),
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),

        if (outcome.success)
          ResultBanner(
            icon: outcome.isPartial
                ? Icons.warning_amber
                : Icons.check_circle_outline,
            tone: outcome.isPartial ? ResultTone.warning : ResultTone.success,
            title: outcome.isPartial
                ? l10n.acceptedPartialTitle
                : l10n.serverAcceptedTitle,
            body: outcome.acceptedResponse ?? l10n.deliveredToServer,
            monospaceBody: outcome.acceptedResponse != null,
          )
        else
          ResultBanner(
            icon: Icons.error_outline,
            tone: ResultTone.error,
            title: l10n.stageFailedTitle(
              failure == null
                  ? l10n.send
                  : l10n.smtpStageLabel(failure.stage),
            ),
            body: (failure?.serverResponse?.isNotEmpty ?? false)
                ? failure!.serverResponse!
                : failure?.summary ?? l10n.unknownError,
            monospaceBody: failure?.serverResponse?.isNotEmpty ?? false,
          ),

        if (failureHint != null)
          ResultBanner(
            icon: Icons.info_outline,
            tone: ResultTone.info,
            title: failure!.isSenderRejection
                ? l10n.serverRefusedSenderTitle
                : l10n.whatThisMeansTitle,
            body: failureHint,
          ),

        if (outcome.rejectedRecipients.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(l10n.refusedRecipientsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final rejected in outcome.rejectedRecipients)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rejected.address, style: theme.textTheme.bodyMedium),
                  SelectableText(
                    rejected.response,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
        ],

        if (outcome.messageId != null) ...[
          const SizedBox(height: 4),
          Text('Message-Id', style: theme.textTheme.labelSmall),
          SelectableText(
            outcome.messageId!,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
          const SizedBox(height: 8),
        ],

        TranscriptExpander(transcript: outcome.transcript),

        const SizedBox(height: 16),
        Row(
          children: [
            if (!outcome.success && onKeepInOutbox != null) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onKeepInOutbox!();
                  },
                  child: Text(l10n.keepInOutbox),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onDone();
                },
                child: Text(outcome.success ? l10n.done : l10n.backToMessage),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
