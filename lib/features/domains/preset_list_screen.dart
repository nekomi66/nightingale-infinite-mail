// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/validation/rfc5322.dart';
import '../../data/models/mail_domain.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';

/// Saved identities for one domain, with reordering and delete.
class PresetListScreen extends ConsumerWidget {
  const PresetListScreen({required this.domainId, super.key});

  final int domainId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final presets = ref.watch(presetsProvider(domainId));
    final domains =
        ref.watch(domainsProvider).value ?? const <MailDomain>[];
    final domain =
        domains.where((MailDomain d) => d.id == domainId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.identitiesTitle),
        bottom: domain == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '@${domain.domain}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ),
        actions: [
          IconButton(
            tooltip: l10n.addIdentity,
            icon: const Icon(Icons.add),
            onPressed: () => context.push(Routes.newPreset(domainId)),
          ),
        ],
      ),
      body: presets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => items.isEmpty
            ? _Empty(domainId: domainId)
            : _PresetList(domainId: domainId, presets: items, domain: domain),
      ),
      floatingActionButton: (presets.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.newPreset(domainId)),
              icon: const Icon(Icons.add),
              label: Text(l10n.addIdentity),
            )
          : null,
    );
  }
}

class _PresetList extends ConsumerWidget {
  const _PresetList({
    required this.domainId,
    required this.presets,
    required this.domain,
  });

  final int domainId;
  final List<IdentityPreset> presets;
  final MailDomain? domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
        itemCount: presets.length,
        onReorderItem: (int oldIndex, int newIndex) {
          final ids = presets.map((IdentityPreset p) => p.id).toList();
          ids.insert(newIndex, ids.removeAt(oldIndex));
          unawaited(
            ref.read(domainRepositoryProvider).reorderPresets(ids),
          );
        },
        itemBuilder: (context, index) {
          final preset = presets[index];
          return Padding(
            key: ValueKey(preset.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Dismissible(
              key: ValueKey('dismiss-${preset.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
              onDismissed: (_) =>
                  ref.read(domainRepositoryProvider).deletePreset(preset.id),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onSecondaryContainer,
                    child: const Icon(Icons.badge_outlined, size: 20),
                  ),
                  title: Text(
                    preset.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    domain == null
                        ? '${preset.localPart}@…'
                        : formatMailbox(
                            displayName: preset.displayName,
                            localPart: preset.localPart,
                            domain: domain!.domain,
                          ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push(Routes.editPreset(domainId, preset.id)),
                ),
              ),
            ),
          );
        },
      );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.domainId});

  final int domainId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.badge_outlined,
                size: 48,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noSavedIdentities,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push(Routes.newPreset(domainId)),
              icon: const Icon(Icons.add),
              label: Text(l10n.addIdentity),
            ),
          ],
        ),
      ),
    );
  }
}
