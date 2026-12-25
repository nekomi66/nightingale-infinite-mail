// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../background/retry_policy.dart';
import '../../data/models/outgoing_message.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';
import '../common/protocol_widgets.dart';

/// Messages waiting to go out, and messages the server refused.
class OutboxScreen extends ConsumerWidget {
  const OutboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final outbox = ref.watch(outboxProvider);
    final draftCount = ref.watch(draftsProvider).value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.queueTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: Routes.drafts,
                    icon: const Icon(Icons.drafts_outlined, size: 18),
                    label: Text(
                      draftCount > 0
                          ? '${l10n.draftsTitle} ($draftCount)'
                          : l10n.draftsTitle,
                    ),
                  ),
                  ButtonSegment(
                    value: Routes.outbox,
                    icon: const Icon(Icons.outbox_outlined, size: 18),
                    label: Text(
                      outbox.value?.isNotEmpty ?? false
                          ? '${l10n.outboxTitle} (${outbox.value!.length})'
                          : l10n.outboxTitle,
                    ),
                  ),
                ],
                selected: const {Routes.outbox},
                showSelectedIcon: false,
                onSelectionChanged: (sel) {
                  if (sel.first != Routes.outbox) context.go(sel.first);
                },
              ),
            ),
          ),
        ),
      ),
      body: outbox.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (items) => items.isEmpty
            ? const _Empty()
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) =>
                    _OutboxTile(message: items[index]),
              ),
      ),
    );
  }
}

class _OutboxTile extends ConsumerStatefulWidget {
  const _OutboxTile({required this.message});

  final OutgoingMessage message;

  @override
  ConsumerState<_OutboxTile> createState() => _OutboxTileState();
}

class _OutboxTileState extends ConsumerState<_OutboxTile> {
  bool _retrying = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final message = widget.message;
    final failed = message.status == MessageStatus.failed;
    final recipientText = message.allRecipients.isEmpty
        ? l10n.noRecipients
        : message.recipientSummary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(
          backgroundColor: failed
              ? scheme.errorContainer
              : scheme.tertiaryContainer,
          foregroundColor: failed
              ? scheme.onErrorContainer
              : scheme.onTertiaryContainer,
          child: Icon(failed ? Icons.error_outline : Icons.schedule, size: 20),
        ),
        title: Text(
          message.subject.isEmpty ? l10n.noSubject : message.subject,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.fromHeader,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontFamily: 'monospace',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${l10n.messageStatusLabel(message.status)} · '
                '${l10n.toRecipientSummary(recipientText)}'
                '${message.retryCount > 0 ? ' · ${l10n.attemptCount(message.retryCount)}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (_nextAttemptLabel(l10n, message) case final label?)
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.outline,
                  ),
                ),
            ],
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.lastResponseLine != null)
                  ResultBanner(
                    icon: Icons.dns_outlined,
                    tone: failed ? ResultTone.error : ResultTone.warning,
                    title: l10n.serverSaidTitle,
                    body: message.lastResponseLine!,
                    monospaceBody: true,
                  )
                else if (message.lastError != null)
                  ResultBanner(
                    icon: Icons.wifi_off,
                    tone: ResultTone.warning,
                    title: l10n.lastAttemptFailedTitle,
                    body: message.lastError!,
                  ),

                if (message.transcript != null)
                  TranscriptExpander(transcript: message.transcript!),

                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.go(Routes.editDraft(message.id!)),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.edit),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _retrying ? null : _retry,
                        icon: _retrying
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(_retrying ? l10n.sending : l10n.retryNow),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _cancel,
                    icon: const Icon(Icons.close),
                    label: Text(l10n.cancelMoveToDrafts),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _nextAttemptLabel(AppLocalizations l10n, OutgoingMessage message) {
    if (message.status != MessageStatus.queued) return null;
    final at = message.nextRetryAt;
    if (at == null) {
      return message.retryCount >= RetryPolicy.maxAttempts
          ? l10n.autoRetryStopped
          : l10n.sendWhenConnected;
    }
    final wait = at.difference(DateTime.now());
    if (wait.isNegative) return l10n.dueNow;
    return l10n.nextAttemptIn(l10n.formatDelay(wait));
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    final result = await ref
        .read(sendCoordinatorProvider)
        .send(widget.message);
    if (!mounted) return;
    setState(() => _retrying = false);
    final l10n = context.l10n;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.outcome.success
              ? l10n.sentSuccessShort
              : result.outcome.failure?.summary ?? l10n.stillFailing,
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    await ref.read(messageRepositoryProvider).save(
      widget.message.copyWith(
        status: MessageStatus.draft,
        updatedAt: DateTime.now(),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.outbox_outlined,
                size: 46,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.outboxEmptyTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.outboxEmptyBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
