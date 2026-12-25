// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';

/// The bottom navigation wrapper around the app's main destinations.
///
/// Kept to 5 comfortable Material 3 destinations so labels never crowd on
/// narrow phones: Drafts and Outbox share the Queue tab with an in-page switch.
class HomeShell extends ConsumerWidget {
  const HomeShell({required this.child, super.key});

  final Widget child;

  int _indexFor(String location) {
    if (location.startsWith(Routes.compose)) return 0;
    if (location.startsWith(Routes.drafts) ||
        location.startsWith(Routes.outbox)) {
      return 1;
    }
    if (location.startsWith(Routes.sent)) return 2;
    if (location.startsWith(Routes.domains)) return 3;
    if (location.startsWith(Routes.settings)) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final location = GoRouterState.of(context).uri.path;
    final outboxItems = ref.watch(outboxProvider).value ?? const [];
    final draftCount = ref.watch(draftsProvider).value?.length ?? 0;
    final queueCount = outboxItems.length + draftCount;
    final hasOutboxAttention = outboxItems.isNotEmpty;

    final tabs = [
      (
        path: Routes.compose,
        icon: Icons.edit_outlined,
        selectedIcon: Icons.edit,
        label: l10n.navWrite,
      ),
      (
        path: hasOutboxAttention ? Routes.outbox : Routes.drafts,
        icon: Icons.inbox_outlined,
        selectedIcon: Icons.inbox,
        label: l10n.navQueue,
      ),
      (
        path: Routes.sent,
        icon: Icons.send_outlined,
        selectedIcon: Icons.send,
        label: l10n.navSent,
      ),
      (
        path: Routes.domains,
        icon: Icons.dns_outlined,
        selectedIcon: Icons.dns,
        label: l10n.navDomains,
      ),
      (
        path: Routes.settings,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: l10n.navSettings,
      ),
    ];

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexFor(location),
        onDestinationSelected: (index) => context.go(tabs[index].path),
        destinations: [
          for (var i = 0; i < tabs.length; i++)
            NavigationDestination(
              icon: i == 1
                  ? _withBadge(
                      Icon(tabs[i].icon),
                      queueCount,
                      urgent: hasOutboxAttention,
                      scheme: Theme.of(context).colorScheme,
                    )
                  : Icon(tabs[i].icon),
              selectedIcon: i == 1
                  ? _withBadge(
                      Icon(tabs[i].selectedIcon),
                      queueCount,
                      urgent: hasOutboxAttention,
                      scheme: Theme.of(context).colorScheme,
                    )
                  : Icon(tabs[i].selectedIcon),
              label: tabs[i].label,
            ),
        ],
      ),
    );
  }

  Widget _withBadge(
    Widget icon,
    int count, {
    required bool urgent,
    required ColorScheme scheme,
  }) => count == 0
      ? icon
      : Badge(
          backgroundColor: urgent ? scheme.error : scheme.primary,
          label: Text('$count'),
          child: icon,
        );
}
