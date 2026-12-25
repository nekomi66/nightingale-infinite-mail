// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../l10n/app_localizations.dart';
import '../../providers.dart';

/// Optional lock in front of the app.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  bool _unlocked = false;
  bool _checking = true;
  bool _prompting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _evaluate();
  }

  Future<void> _evaluate() async {
    final settings = await ref.read(settingsRepositoryProvider).get();
    if (!mounted) return;

    if (!settings.biometricLockEnabled) {
      setState(() {
        _unlocked = true;
        _checking = false;
      });
      return;
    }
    setState(() => _checking = false);
    await _authenticate();
  }

  Future<void> _authenticate() async {
    if (_prompting) return;
    final l10n = context.l10n;
    setState(() {
      _prompting = true;
      _error = null;
    });

    try {
      final ok = await LocalAuthentication().authenticate(
        localizedReason: l10n.unlockReason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (!mounted) return;
      setState(() {
        _unlocked = ok;
        _prompting = false;
        _error = ok ? null : l10n.notUnlocked;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _prompting = false;
        _error = l10n.authDeviceError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const _Blank(child: CircularProgressIndicator());
    }
    if (_unlocked) return widget.child;

    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return _Blank(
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
              child: Icon(Icons.lock_outline, size: 48, color: scheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.appLockedTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _prompting ? null : _authenticate,
              icon: const Icon(Icons.fingerprint),
              label: Text(l10n.unlockButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blank extends StatelessWidget {
  const _Blank({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: child));
}
