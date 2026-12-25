// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// Modified by nekomi66 (2026) — Nightingale Infinite Mail
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Nightingale Infinite Mail (a modified distribution of
// Manymail), distributed under the GNU General Public License v3 or later.
// See the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app's licence identity, upstream attribution, and GPL-3.0-or-later
/// notices required for modified distributions (GPLv3 §5).
abstract final class Licensing {
  const Licensing._();

  static const appName = 'Nightingale Infinite Mail';
  static const tagline = 'Many addresses, one app';

  /// Kept in step with `version:` in pubspec.yaml.
  static const version = '1.0.0';

  /// Current maintainer of this modified distribution.
  static const maintainer = 'nekomi66';
  static const maintainerUrl = 'https://github.com/nekomi66';

  /// Public source repository for this distribution (GPLv3 §6).
  static const sourceUrl = 'https://github.com/nekomi66/nightingale-infinite-mail';

  /// Upstream project attribution (retained per GPLv3 §5(a)).
  static const upstreamName = 'Manymail';
  static const upstreamAuthor = 'Bunny Pranav';
  static const upstreamUrl = 'https://github.com/bunnypranav/Manymail';

  static const copyright =
      'Copyright (C) 2026 Bunny Pranav\n'
      'Modified by nekomi66 (2026)';

  static const spdx = 'GPL-3.0-or-later';

  static const licenseName = 'GNU General Public License v3.0 or later';

  /// The short notice GPL-3.0 section 0 calls "Appropriate Legal Notices":
  /// copyright, modification notice, no warranty, and how to get the source.
  static const legalese =
      '$copyright\n\n'
      'Nightingale Infinite Mail is a modified version of Manymail '
      '(originally by Bunny Pranav, $upstreamUrl), maintained by $maintainer '
      '($sourceUrl).\n\n'
      'This program is free software: you can redistribute it and/or modify it '
      'under the terms of the GNU General Public License as published by the '
      'Free Software Foundation, either version 3 of the License, or (at your '
      'option) any later version.\n\n'
      'This program is distributed in the hope that it will be useful, but '
      'WITHOUT ANY WARRANTY; without even the implied warranty of '
      'MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU '
      'General Public License for more details.';

  static var _registered = false;

  /// Adds the bundled `LICENSE` file to Flutter's licence registry.
  static void registerAppLicense() {
    if (_registered) return;
    _registered = true;

    LicenseRegistry.addLicense(() async* {
      try {
        final text = await rootBundle.loadString('LICENSE');
        yield LicenseEntryWithLineBreaks(const [appName], text);
      } catch (error) {
        debugPrint('Could not load bundled LICENSE: $error');
        yield const LicenseEntryWithLineBreaks(
          [appName],
          '$legalese\n\n'
          'The full licence text could not be loaded from this build. '
          'It is available at https://www.gnu.org/licenses/gpl-3.0.txt',
        );
      }
    });
  }
}
