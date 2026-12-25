// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// User-selected display language.
enum AppLocaleOption {
  /// Simplified Chinese (default for this build).
  zh,

  /// English.
  en,

  /// Follow the device locale.
  system;

  Locale? get locale => switch (this) {
    AppLocaleOption.zh => const Locale('zh', 'CN'),
    AppLocaleOption.en => const Locale('en'),
    AppLocaleOption.system => null,
  };
}

/// Lightweight UI preferences stored separately from the SQLite schema so
/// existing database migrations and config exports remain untouched.
class UiPreferences {
  const UiPreferences({
    this.localeOption = AppLocaleOption.zh,
    this.themeMode = ThemeMode.system,
  });

  final AppLocaleOption localeOption;
  final ThemeMode themeMode;

  UiPreferences copyWith({
    AppLocaleOption? localeOption,
    ThemeMode? themeMode,
  }) => UiPreferences(
    localeOption: localeOption ?? this.localeOption,
    themeMode: themeMode ?? this.themeMode,
  );

  Map<String, dynamic> toJson() => {
    'localeOption': localeOption.name,
    'themeMode': themeMode.name,
  };

  factory UiPreferences.fromJson(Map<String, dynamic> json) {
    final localeName = json['localeOption'] as String?;
    final themeName = json['themeMode'] as String?;
    return UiPreferences(
      localeOption: AppLocaleOption.values.firstWhere(
        (v) => v.name == localeName,
        orElse: () => AppLocaleOption.zh,
      ),
      themeMode: ThemeMode.values.firstWhere(
        (v) => v.name == themeName,
        orElse: () => ThemeMode.system,
      ),
    );
  }
}

class UiPreferencesNotifier extends Notifier<UiPreferences> {
  @override
  UiPreferences build() {
    unawaited(_load());
    return const UiPreferences();
  }

  Future<File?> _prefsFile() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return File(p.join(dir.path, 'ui_preferences.json'));
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    try {
      final file = await _prefsFile();
      if (file == null || !await file.exists()) return;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        state = UiPreferences.fromJson(decoded);
      }
    } catch (_) {
      // Keep defaults if the file is absent or unreadable.
    }
  }

  Future<void> _save(UiPreferences next) async {
    try {
      final file = await _prefsFile();
      if (file == null) return;
      await file.writeAsString(jsonEncode(next.toJson()));
    } catch (_) {
      // Non-fatal in headless/test environments.
    }
  }

  Future<void> setLocaleOption(AppLocaleOption option) async {
    final next = state.copyWith(localeOption: option);
    state = next;
    await _save(next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final next = state.copyWith(themeMode: mode);
    state = next;
    await _save(next);
  }
}

final uiPreferencesProvider =
    NotifierProvider<UiPreferencesNotifier, UiPreferences>(
      UiPreferencesNotifier.new,
    );
