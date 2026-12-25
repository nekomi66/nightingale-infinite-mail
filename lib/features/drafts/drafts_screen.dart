// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/outgoing_message.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';

/// Saved and auto-saved drafts.
class DraftsScreen extends ConsumerWidget {
  const DraftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final drafts = ref.watch(draftsProvider);
    final outboxCount = ref.watch(outboxProvider).value?.length ?? 0;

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
                      drafts.value?.isNotEmpty ?? false
                          ? '${l10n.draftsTitle} (${drafts.value!.length})'
                          : l10n.draftsTitle,
                    ),
                  ),
                  ButtonSegment(
                    value: Routes.outbox,
                    icon: const Icon(Icons.outbox_outlined, size: 18),
                    label: Text(
                      outboxCount > 0
                          ? '${l10n.outboxTitle} ($outboxCount)'
                          : l10n.outboxTitle,
                    ),
                  ),
                ],
                selected: const {Routes.drafts},
                showSelectedIcon: false,
                onSelectionChanged: (sel) {
                  if (sel.first != Routes.drafts) context.go(sel.first);
                },
              ),
            ),
          ),
        ),
      ),
      body: drafts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (items) => items.isEmpty
            ? const _Empty()
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) =>
                    _DraftTile(message: items[index]),
              ),
      ),
    );
  }
}

class _DraftTile extends ConsumerWidget {
  const _DraftTile({required this.message});

  final OutgoingMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final recipientText = message.allRecipients.isEmpty
        ? l10n.noRecipients
        : message.recipientSummary;

    return Dismissible(
      key: ValueKey(message.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline,
          color: scheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => _deleteWithUndo(context, ref),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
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
                  l10n.toRecipientSummary(recipientText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          trailing: Text(
            l10n.formatShortDate(message.updatedAt),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
          ),
          onTap: () => context.go(Routes.editDraft(message.id!)),
        ),
      ),
    );
  }

  Future<void> _deleteWithUndo(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repository = ref.read(messageRepositoryProvider);
    final snapshot = message;
    await repository.delete(snapshot.id!);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.draftDeleted),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => repository.insert(snapshot.copyWith(id: null)),
        ),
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
                Icons.drafts_outlined,
                size: 46,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noDraftsTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noDraftsBody,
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
