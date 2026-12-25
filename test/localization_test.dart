// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manymail/data/ui_preferences.dart';
import 'package:manymail/l10n/app_localizations.dart';

void main() {
  group('AppLocalizations', () {
    test('returns Chinese strings for zh locale', () {
      const zh = AppLocalizations(Locale('zh', 'CN'));
      expect(zh.isZh, isTrue);
      expect(zh.navWrite, '写邮件');
      expect(zh.send, '发送');
      expect(zh.generateRandomAlias, '随机生成别名');
    });

    test('returns English strings for en locale', () {
      const en = AppLocalizations(Locale('en'));
      expect(en.isZh, isFalse);
      expect(en.navWrite, 'Write');
      expect(en.send, 'Send');
      expect(en.generateRandomAlias, 'Generate random alias');
    });
  });

  group('UiPreferences', () {
    test('round-trips JSON serialization', () {
      const prefs = UiPreferences(
        localeOption: AppLocaleOption.en,
        themeMode: ThemeMode.dark,
      );
      final restored = UiPreferences.fromJson(prefs.toJson());
      expect(restored.localeOption, AppLocaleOption.en);
      expect(restored.themeMode, ThemeMode.dark);
    });

    test('defaults to Simplified Chinese and system theme', () {
      const prefs = UiPreferences();
      expect(prefs.localeOption, AppLocaleOption.zh);
      expect(prefs.themeMode, ThemeMode.system);
    });
  });
}
