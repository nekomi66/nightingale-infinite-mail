// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/licensing.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/mail_domain.dart';
import '../../data/models/message_attachment.dart';
import '../../data/ui_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'export_import/config_crypto.dart';
import 'export_import/config_export.dart';

/// Preferences, language/theme switching, backup and the about page.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settingsAsync = ref.watch(settingsProvider);
    final domains = ref.watch(domainsProvider).value ?? const <MailDomain>[];
    final uiPrefs = ref.watch(uiPreferencesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (settings) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 36),
          children: [
            _SectionCard(
              title: l10n.appearanceSection,
              icon: Icons.palette_outlined,
              children: [
                ListTile(
                  leading: const Icon(Icons.language_outlined),
                  title: Text(l10n.languageTitle),
                  subtitle: Text(l10n.localeOptionLabel(uiPrefs.localeOption)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _chooseLanguage(context, ref, uiPrefs),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(l10n.themeTitle),
                  subtitle: Text(_themeLabel(l10n, uiPrefs.themeMode)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _chooseTheme(context, ref, uiPrefs),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: l10n.composingSection,
              icon: Icons.edit_outlined,
              children: [
                ListTile(
                  title: Text(l10n.defaultDomainSetting),
                  subtitle: Text(
                    _defaultDomainLabel(l10n, settings, domains),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _chooseDefaultDomain(context, ref, domains),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(l10n.startRichTextTitle),
                  subtitle: Text(l10n.startRichTextSubtitle),
                  value: settings.composeHtmlByDefault,
                  onChanged: (value) => ref
                      .read(settingsRepositoryProvider)
                      .update((s) => s.copyWith(composeHtmlByDefault: value)),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(l10n.signatureTitle),
                  subtitle: Text(
                    settings.defaultSignature?.isNotEmpty ?? false
                        ? settings.defaultSignature!.split('\n').first
                        : l10n.signatureNone,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editSignature(context, ref, settings),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: l10n.attachmentsHistorySection,
              icon: Icons.history_outlined,
              children: [
                ListTile(
                  title: Text(l10n.warnAboveTitle),
                  subtitle: Text(
                    l10n.attachmentsThresholdSubtitle(
                      formatBytes(settings.attachmentWarnBytes),
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _chooseThreshold(context, ref, settings),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(l10n.keepSentAttachmentsTitle),
                  subtitle: Text(l10n.keepSentAttachmentsSubtitle),
                  value: settings.keepSentAttachments,
                  onChanged: (value) => ref
                      .read(settingsRepositoryProvider)
                      .update((s) => s.copyWith(keepSentAttachments: value)),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(l10n.keepSentHistoryTitle),
                  subtitle: Text(
                    settings.keepSentForever
                        ? l10n.keepForever
                        : l10n.keepForDays(settings.sentLogRetentionDays),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _chooseRetention(context, ref, settings),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: l10n.securitySection,
              icon: Icons.shield_outlined,
              children: [
                SwitchListTile(
                  title: Text(l10n.lockAppTitle),
                  subtitle: Text(l10n.lockAppSubtitle),
                  value: settings.biometricLockEnabled,
                  onChanged: (value) => ref
                      .read(settingsRepositoryProvider)
                      .update((s) => s.copyWith(biometricLockEnabled: value)),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: l10n.backupSection,
              icon: Icons.backup_outlined,
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(l10n.exportEncryptedTitle),
                  subtitle: Text(l10n.exportEncryptedSubtitle),
                  onTap: () => _exportEncrypted(context, ref),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.lock_open),
                  title: Text(l10n.exportPlainTitle),
                  subtitle: Text(l10n.exportPlainSubtitle),
                  onTap: () => _exportPlain(context, ref),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: Text(l10n.importConfigTitle),
                  onTap: () => _import(context, ref),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: l10n.aboutSection,
              icon: Icons.info_outline,
              children: [
                ListTile(
                  title: const Text(Licensing.appName),
                  subtitle: Text(l10n.versionLine(Licensing.version)),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(l10n.developerTitle),
                  subtitle: Text(
                    l10n.developerSubtitle(
                      Licensing.maintainer,
                      Licensing.maintainerUrl,
                      Licensing.upstreamAuthor,
                      Licensing.upstreamName,
                    ),
                  ),
                  isThreeLine: true,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.balance_outlined),
                  title: Text(l10n.licenceTitle),
                  subtitle: Text(
                    l10n.licenceSubtitle(
                      Licensing.licenseName,
                      Licensing.copyright,
                    ),
                  ),
                  isThreeLine: true,
                  onTap: () => _showLicences(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.code),
                  title: Text(l10n.openSourceLicencesTitle),
                  subtitle: Text(l10n.openSourceLicencesSubtitle),
                  onTap: () => _showLicences(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: Text(l10n.sourceCodeTitle),
                  subtitle: Text(
                    l10n.sourceCodeSubtitle(
                      Licensing.sourceUrl,
                      Licensing.upstreamUrl,
                    ),
                  ),
                  isThreeLine: true,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(l10n.privacyTitle),
                  subtitle: Text(l10n.privacySubtitle),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(l10n.passwordsTitle),
                  subtitle: Text(l10n.passwordsSubtitle),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _themeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
    ThemeMode.system => l10n.themeSystem,
    ThemeMode.light => l10n.themeLight,
    ThemeMode.dark => l10n.themeDark,
  };

  Future<void> _chooseLanguage(
    BuildContext context,
    WidgetRef ref,
    UiPreferences prefs,
  ) async {
    final l10n = context.l10n;
    final chosen = await showDialog<AppLocaleOption>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.languageTitle),
        children: [
          for (final opt in AppLocaleOption.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(opt),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.localeOptionLabel(opt))),
                  if (opt == prefs.localeOption)
                    Icon(
                      Icons.check,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await ref.read(uiPreferencesProvider.notifier).setLocaleOption(chosen);
  }

  Future<void> _chooseTheme(
    BuildContext context,
    WidgetRef ref,
    UiPreferences prefs,
  ) async {
    final l10n = context.l10n;
    final chosen = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.themeTitle),
        children: [
          for (final mode in ThemeMode.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(mode),
              child: Row(
                children: [
                  Expanded(child: Text(_themeLabel(l10n, mode))),
                  if (mode == prefs.themeMode)
                    Icon(
                      Icons.check,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await ref.read(uiPreferencesProvider.notifier).setThemeMode(chosen);
  }

  String _defaultDomainLabel(
    AppLocalizations l10n,
    AppSettings settings,
    List<MailDomain> domains,
  ) {
    if (domains.isEmpty) return l10n.noDomainsConfiguredTitle;
    final marked = domains.where((d) => d.isDefault).firstOrNull;
    return marked == null
        ? l10n.firstConfigured(domains.first.label)
        : '${marked.label} · @${marked.domain}';
  }

  Future<void> _chooseDefaultDomain(
    BuildContext context,
    WidgetRef ref,
    List<MailDomain> domains,
  ) async {
    if (domains.isEmpty) return;
    final l10n = context.l10n;
    final chosen = await showDialog<MailDomain>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.defaultDomainSetting),
        children: [
          for (final domain in domains)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(domain),
              child: Text('${domain.label} · @${domain.domain}'),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await ref.read(domainRepositoryProvider).setDefault(chosen.id);
  }

  Future<void> _editSignature(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final l10n = context.l10n;
    final controller = TextEditingController(
      text: settings.defaultSignature ?? '',
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signatureTitle),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: '—\nManymail',
            helperText: l10n.signatureHelper,
            helperMaxLines: 2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    await ref
        .read(settingsRepositoryProvider)
        .update(
          (s) =>
              s.copyWith(defaultSignature: saved.trim().isEmpty ? null : saved),
        );
  }

  Future<void> _chooseThreshold(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final l10n = context.l10n;
    const options = [5, 10, 20, 25, 50];
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.warnAboveTitle),
        children: [
          for (final mb in options)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(mb),
              child: Text('$mb MB'),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await ref
        .read(settingsRepositoryProvider)
        .update((s) => s.copyWith(attachmentWarnBytes: chosen * 1024 * 1024));
  }

  Future<void> _chooseRetention(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final l10n = context.l10n;
    final options = {
      0: l10n.retentionOptionForever,
      30: l10n.retentionOption30,
      90: l10n.retentionOption90,
      365: l10n.retentionOption365,
    };
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.keepSentHistoryTitle),
        children: [
          for (final entry in options.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
    );
    if (chosen == null) return;

    await ref
        .read(settingsRepositoryProvider)
        .update((s) => s.copyWith(sentLogRetentionDays: chosen));
    final pruned = await ref
        .read(messageRepositoryProvider)
        .pruneSentOlderThan(chosen);
    if (context.mounted && pruned > 0) {
      _snack(context, l10n.prunedSentMessages(pruned));
    }
  }

  // ------------------------------------------------------------ export

  Future<void> _exportEncrypted(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final passphrase = await _askForPassphrase(
      context,
      title: l10n.choosePassphraseTitle,
      message: l10n.choosePassphraseBody,
      confirm: true,
    );
    if (passphrase == null || !context.mounted) return;

    _snack(context, l10n.encrypting);
    try {
      final contents = await ConfigExport(
        domains: ref.read(domainRepositoryProvider),
        settings: ref.read(settingsRepositoryProvider),
      ).encryptedFile(passphrase);

      final uri = await _save(
        contents,
        'manymail-config',
        '.mmconfig.json',
        dialogTitle: l10n.saveConfigDialogTitle,
      );
      if (!context.mounted) return;
      if (uri == null) {
        _snack(context, l10n.exportCancelled);
        return;
      }
      _showWrittenTo(context, uri, encrypted: true);
    } catch (error) {
      if (context.mounted) _snack(context, l10n.exportFailed(error));
    }
  }

  Future<void> _exportPlain(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.exportPlainConfirmTitle),
        content: Text(l10n.exportPlainConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.exportWithoutPasswords),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return;

    try {
      final contents = await ConfigExport(
        domains: ref.read(domainRepositoryProvider),
        settings: ref.read(settingsRepositoryProvider),
      ).plainFile();

      final uri = await _save(
        contents,
        'manymail-config-plain',
        '.json',
        dialogTitle: l10n.saveConfigDialogTitle,
      );
      if (!context.mounted) return;
      if (uri == null) {
        _snack(context, l10n.exportCancelled);
        return;
      }
      _showWrittenTo(context, uri, encrypted: false);
    } catch (error) {
      if (context.mounted) _snack(context, l10n.exportFailed(error));
    }
  }

  static const String _downloadsUri =
      'content://com.android.externalstorage.documents/document/primary%3ADownload';

  Future<Uri?> _save(
    String contents,
    String baseName,
    String extension, {
    required String dialogTitle,
  }) {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}';

    return FilePicker.saveFile(
      fileName: '$baseName-$stamp$extension',
      bytes: Uint8List.fromList(utf8.encode(contents)),
      mimeType: 'application/json',
      dialogTitle: dialogTitle,
      initialDirectory: _downloadsUri,
    );
  }

  String _readableLocation(Uri uri) {
    if (uri.scheme == 'file') return uri.toFilePath();

    final path = Uri.decodeFull(uri.hasScheme ? uri.path : uri.toString());
    final colon = path.indexOf(':');
    if (colon >= 0 && colon < path.length - 1) return path.substring(colon + 1);
    return path;
  }

  void _showWrittenTo(
    BuildContext context,
    Uri uri, {
    required bool encrypted,
  }) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          encrypted ? l10n.encryptedExportSaved : l10n.plainExportSaved,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!encrypted)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(l10n.passwordsNotIncluded),
              ),
            SelectableText(
              _readableLocation(uri),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ import

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final picked = await FilePicker.pickFile(dialogTitle: l10n.importDialogTitle);
    final path = picked?.path;
    if (path == null || !context.mounted) return;

    final contents = await File(path).readAsString();
    final importer = ConfigImport(
      domains: ref.read(domainRepositoryProvider),
      settings: ref.read(settingsRepositoryProvider),
    );

    ImportPreview preview;
    try {
      preview = await importer.preview(fileContents: contents);
    } on ConfigCryptoException catch (error) {
      if (!error.message.contains('encrypted')) {
        if (context.mounted) _snack(context, error.message);
        return;
      }
      if (!context.mounted) return;
      final passphrase = await _askForPassphrase(
        context,
        title: l10n.passphraseTitle,
        message: l10n.fileIsEncrypted,
        confirm: false,
      );
      if (passphrase == null || !context.mounted) return;
      try {
        preview = await importer.preview(
          fileContents: contents,
          passphrase: passphrase,
        );
      } on ConfigCryptoException catch (error) {
        if (context.mounted) _snack(context, error.message);
        return;
      }
    }

    if (!context.mounted) return;
    final mode = await showDialog<ImportMode>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.importDomainsConfirmTitle(preview.domains.length)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!preview.hasPasswords)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(l10n.importNoPasswordsNotice),
              ),
            for (final mode in ImportMode.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.importModeLabel(mode)),
                subtitle: Text(l10n.importModeDescription(mode)),
                onTap: () => Navigator.of(context).pop(mode),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
    if (mode == null) return;

    final count = await importer.apply(preview, mode);
    if (context.mounted) {
      _snack(context, l10n.importedDomains(count));
    }
  }

  Future<String?> _askForPassphrase(
    BuildContext context, {
    required String title,
    required String message,
    required bool confirm,
  }) async {
    final l10n = context.l10n;
    final first = TextEditingController();
    final second = TextEditingController();
    String? error;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message),
                const SizedBox(height: 12),
                TextField(
                  controller: first,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l10n.passphraseLabel),
                ),
                if (confirm) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: second,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.repeatPassphraseLabel,
                    ),
                  ),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () {
                  if (first.text.isEmpty) {
                    setState(() => error = l10n.passphraseRequired);
                    return;
                  }
                  if (confirm && first.text != second.text) {
                    setState(() => error = l10n.passphraseMismatch);
                    return;
                  }
                  Navigator.of(context).pop(first.text);
                },
                child: Text(l10n.continueLabel),
              ),
            ],
          );
        },
      ),
    );
    first.dispose();
    second.dispose();
    return result;
  }

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
          child: Row(
            children: [
              Icon(icon, size: 17, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

void _showLicences(BuildContext context) {
  showLicensePage(
    context: context,
    applicationName: Licensing.appName,
    applicationVersion: 'v${Licensing.version}',
    applicationLegalese: Licensing.legalese,
    applicationIcon: const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Icon(Icons.mail_outline, size: 48),
    ),
  );
}
