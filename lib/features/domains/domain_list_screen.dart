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

import '../../data/models/mail_domain.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';

/// Lists configured domains with add / edit / duplicate / delete and drag
/// reordering.
class DomainListScreen extends ConsumerWidget {
  const DomainListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final domains = ref.watch(domainsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.domainsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addDomain,
            icon: const Icon(Icons.add),
            onPressed: () => context.push(Routes.newDomain),
          ),
        ],
      ),
      body: domains.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _ErrorView(error: error),
        data: (items) => items.isEmpty
            ? const _EmptyView()
            : _DomainList(domains: items),
      ),
      floatingActionButton: (domains.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.newDomain),
              icon: const Icon(Icons.add),
              label: Text(l10n.addDomain),
            )
          : null,
    );
  }
}

class _DomainList extends ConsumerWidget {
  const _DomainList({required this.domains});

  final List<MailDomain> domains;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
        itemCount: domains.length,
        onReorderItem: (int oldIndex, int newIndex) {
          final ids = domains.map((MailDomain d) => d.id).toList();
          final moved = ids.removeAt(oldIndex);
          ids.insert(newIndex, moved);
          unawaited(ref.read(domainRepositoryProvider).reorder(ids));
        },
        itemBuilder: (context, index) {
          final domain = domains[index];
          return Padding(
            key: ValueKey(domain.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: _DomainCard(domain: domain),
          );
        },
      );
}

class _DomainCard extends ConsumerWidget {
  const _DomainCard({required this.domain});

  final MailDomain domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(Routes.editDomain(domain.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Text(
                      domain.label.isEmpty
                          ? '?'
                          : domain.label[0].toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                domain.label,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (domain.isDefault) ...[
                              const SizedBox(width: 8),
                              _Chip(label: l10n.defaultBadge),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${domain.domain}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.primary,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  _DomainMenu(domain: domain),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    domain.security.isEncrypted
                        ? Icons.lock_outline
                        : Icons.lock_open,
                    size: 15,
                    color: domain.security.isEncrypted
                        ? scheme.onSurfaceVariant
                        : scheme.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${domain.host}:${domain.port} · '
                      '${l10n.securityLabel(domain.security)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => context.push(Routes.presets(domain.id)),
                    icon: const Icon(Icons.badge_outlined, size: 17),
                    label: Text(l10n.identitiesMenu),
                  ),
                ],
              ),
              if (domain.sendsCredentialsInCleartext)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.cleartextWarningShort,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DomainMenu extends ConsumerWidget {
  const _DomainMenu({required this.domain});

  final MailDomain domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      onSelected: (value) => _handle(context, ref, value),
      itemBuilder: (context) => [
        PopupMenuItem(value: 'edit', child: Text(l10n.edit)),
        PopupMenuItem(value: 'presets', child: Text(l10n.identitiesMenu)),
        PopupMenuItem(value: 'duplicate', child: Text(l10n.duplicateMenu)),
        if (!domain.isDefault)
          PopupMenuItem(value: 'default', child: Text(l10n.makeDefaultMenu)),
        PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
      ],
    );
  }

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final repository = ref.read(domainRepositoryProvider);
    switch (action) {
      case 'edit':
        unawaited(context.push(Routes.editDomain(domain.id)));
      case 'presets':
        unawaited(context.push(Routes.presets(domain.id)));
      case 'duplicate':
        await repository.duplicate(domain.id);
      case 'default':
        await repository.setDefault(domain.id);
      case 'delete':
        await _confirmDelete(context, ref);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(domainRepositoryProvider);
    final referencing = await repository.referencingMessageCount(domain.id);
    if (!context.mounted) return;
    final l10n = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteDomainTitle(domain.label)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteDomainBody),
            if (referencing > 0) ...[
              const SizedBox(height: 12),
              Text(l10n.deleteDomainReferencing(referencing)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed ?? false) await repository.delete(domain.id);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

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
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.dns_outlined,
                size: 48,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noDomainsYetTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noDomainsYetBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push(Routes.newDomain),
              icon: const Icon(Icons.add),
              label: Text(l10n.addDomain),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(context.l10n.couldNotLoadDomains(error)),
    ),
  );
}
