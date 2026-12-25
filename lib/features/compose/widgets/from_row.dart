// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/validation/rfc5322.dart';
import '../../../data/models/mail_domain.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers.dart';
import '../../../routing/app_router.dart';

/// The sender identity editor: domain, saved-identity quick-pick, random alias
/// generator, quick-save preset action, and the two free-text fields that make
/// this app what it is.
class FromRow extends ConsumerWidget {
  const FromRow({
    required this.domains,
    required this.selectedDomain,
    required this.localPart,
    required this.displayName,
    required this.onDomainChanged,
    required this.onLocalPartChanged,
    required this.onDisplayNameChanged,
    required this.onPresetSelected,
    required this.localPartController,
    required this.displayNameController,
    this.onGenerateRandomAlias,
    this.onQuickSaveIdentity,
    super.key,
  });

  final List<MailDomain> domains;
  final MailDomain? selectedDomain;
  final String localPart;
  final String displayName;
  final ValueChanged<MailDomain> onDomainChanged;
  final ValueChanged<String> onLocalPartChanged;
  final ValueChanged<String> onDisplayNameChanged;
  final ValueChanged<IdentityPreset> onPresetSelected;
  final VoidCallback? onGenerateRandomAlias;
  final VoidCallback? onQuickSaveIdentity;

  final TextEditingController localPartController;
  final TextEditingController displayNameController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final domain = selectedDomain;
    final validation = validateLocalPart(localPart);
    final canQuickSave = domain != null && localPart.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.alternate_email,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.fromSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (onQuickSaveIdentity != null && canQuickSave)
                  TextButton.icon(
                    onPressed: onQuickSaveIdentity,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: Text(l10n.saveAsIdentity),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField<int>(
              initialValue: domain?.id,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.domainLabel,
                prefixIcon: const Icon(Icons.dns_outlined, size: 20),
              ),
              items: [
                for (final d in domains)
                  DropdownMenuItem(
                    value: d.id,
                    child: Text(
                      '${d.label} · @${d.domain}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) {
                final next = domains.where((d) => d.id == id).firstOrNull;
                if (next != null) onDomainChanged(next);
              },
            ),

            if (domain != null)
              _PresetChips(
                domainId: domain.id,
                currentLocalPart: localPart,
                currentDisplayName: displayName,
                onSelected: onPresetSelected,
              ),

            const SizedBox(height: 12),

            // Measure the `@domain` suffix so long domains never squeeze the
            // alias input down to a few characters.
            LayoutBuilder(
              builder: (context, constraints) {
                final suffix = domain == null ? '' : '@${domain.domain}';
                final suffixWidth = _textWidth(
                  suffix,
                  theme.textTheme.bodyLarge,
                  constraints.maxWidth,
                );

                const fieldPadding = 64.0;
                const minTypingRoom = 96.0;
                const minDisplayWidth = 120.0;
                const gap = 10.0;

                final wanted = suffixWidth + fieldPadding + minTypingRoom;
                final addressWidth = math.max(
                  wanted,
                  (constraints.maxWidth - gap) * 4 / 7,
                );

                final fitsSideBySide =
                    addressWidth + gap + minDisplayWidth <=
                    constraints.maxWidth;

                final suffixBelow =
                    constraints.maxWidth - suffixWidth - fieldPadding <
                    minTypingRoom;

                final address = TextField(
                  controller: localPartController,
                  decoration: InputDecoration(
                    labelText: l10n.addressLabel,
                    hintText: l10n.addressHint,
                    suffixText: suffixBelow || domain == null ? null : suffix,
                    helperText: suffixBelow ? suffix : null,
                    helperMaxLines: 2,
                    errorText: localPart.isEmpty
                        ? null
                        : l10n.localPartHint(validation),
                    errorMaxLines: 2,
                    suffixIcon: onGenerateRandomAlias == null
                        ? null
                        : IconButton(
                            tooltip: l10n.generateRandomAlias,
                            icon: const Icon(Icons.casino_outlined, size: 20),
                            onPressed: onGenerateRandomAlias,
                          ),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.none,
                  onChanged: onLocalPartChanged,
                );

                final displayNameField = TextField(
                  controller: displayNameController,
                  decoration: InputDecoration(
                    labelText: l10n.displayNameLabel,
                    hintText: l10n.displayNameHint,
                  ),
                  onChanged: onDisplayNameChanged,
                );

                if (!suffixBelow && fitsSideBySide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: addressWidth, child: address),
                      const SizedBox(width: gap),
                      Expanded(child: displayNameField),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    address,
                    const SizedBox(height: 12),
                    displayNameField,
                  ],
                );
              },
            ),

            const SizedBox(height: 12),
            _Preview(
              text: domain == null
                  ? l10n.chooseDomainPlaceholder
                  : formatMailbox(
                      displayName: displayName,
                      localPart: localPart,
                      domain: domain.domain,
                    ),
              copyValue: domain == null || localPart.trim().isEmpty
                  ? null
                  : '${localPart.trim()}@${domain.domain}',
              muted: domain == null || localPart.isEmpty,
            ),
          ],
        ),
      ),
    );
  }
}

/// Saved identities for the selected domain, as tappable chips with a quick-add
/// shortcut.
class _PresetChips extends ConsumerWidget {
  const _PresetChips({
    required this.domainId,
    required this.currentLocalPart,
    required this.currentDisplayName,
    required this.onSelected,
  });

  final int domainId;
  final String currentLocalPart;
  final String currentDisplayName;
  final ValueChanged<IdentityPreset> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final presets = ref.watch(presetsProvider(domainId)).value ?? const [];
    if (presets.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final preset in presets) ...[
              ChoiceChip(
                label: Text(preset.name),
                selected:
                    preset.localPart == currentLocalPart &&
                    preset.displayName == currentDisplayName,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSelected(preset),
              ),
              const SizedBox(width: 6),
            ],
            ActionChip(
              avatar: const Icon(Icons.tune, size: 16),
              label: Text(l10n.manageIdentities),
              visualDensity: VisualDensity.compact,
              onPressed: () => context.push(Routes.presets(domainId)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live preview of the assembled From header with one-tap copy.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.text,
    required this.muted,
    this.copyValue,
  });

  final String text;
  final bool muted;
  final String? copyValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: copyValue == null
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: copyValue!));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${l10n.copied}: $copyValue')),
                );
              }
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.recipientsWillSee,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: muted ? scheme.outline : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (copyValue != null)
              Icon(
                Icons.copy_rounded,
                size: 16,
                color: scheme.primary,
              ),
          ],
        ),
      ),
    );
  }
}

/// Width the given text occupies, so the layout can react to a long domain
/// instead of assuming one fits.
double _textWidth(String text, TextStyle? style, double maxWidth) {
  if (text.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: maxWidth);
  return painter.width;
}
