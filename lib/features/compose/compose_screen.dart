// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/rich_text/body_converter.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/mail_domain.dart';
import '../../data/models/message_attachment.dart';
import '../../data/models/outgoing_message.dart';
import '../../data/share_intake.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';
import 'widgets/attachment_list.dart';
import 'widgets/custom_headers_editor.dart';
import 'widgets/from_row.dart';
import 'widgets/recipient_field.dart';
import 'widgets/rich_body_editor.dart';
import 'widgets/send_result_sheet.dart';

/// The composer — the app's home screen.
class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key, this.draftId});

  /// Set when reopening an existing draft or outbox entry.
  final int? draftId;

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen>
    with WidgetsBindingObserver {
  static const _aliasChars = 'abcdefghjkmnpqrstuvwxyz23456789';

  final _localPart = TextEditingController();
  final _displayName = TextEditingController();
  final _subject = TextEditingController();
  final _plainBody = TextEditingController();
  final _replyTo = TextEditingController();

  late final QuillController _quill = QuillController.basic();
  final FocusNode _quillFocus = FocusNode();

  OutgoingMessage? _message;
  List<MessageAttachment> _attachments = const [];

  bool _loading = true;
  bool _sending = false;
  bool _showCcBcc = false;
  bool _showAdvanced = false;

  Timer? _autosaveTimer;
  bool _finished = false;
  StreamSubscription<SharedContent>? _shareSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _quill.addListener(_scheduleAutosave);
    _load();
    _listenForShares();
  }

  void _listenForShares() {
    if (widget.draftId != null) return;

    final intake = ref.read(shareIntakeProvider);
    _shareSubscription = intake.stream().listen(_acceptShared);
    unawaited(
      intake.initial().then((content) {
        if (content != null && !content.isEmpty) _acceptShared(content);
      }),
    );
  }

  Future<void> _acceptShared(SharedContent content) async {
    if (!mounted || content.isEmpty) return;

    final text = content.text;
    if (text != null && text.trim().isNotEmpty) {
      if (_message?.isHtml ?? true) {
        _quill.document.insert(_quill.document.length - 1, text);
      } else {
        _plainBody.text = _plainBody.text.isEmpty
            ? text
            : [_plainBody.text, text].join('\n');
      }
    }

    if (content.files.isNotEmpty) {
      final messageId = await _ensureSaved();
      if (messageId != null) {
        final repository = ref.read(attachmentRepositoryProvider);
        for (final file in content.files) {
          await repository.add(messageId: messageId, source: file);
        }
        await _reloadAttachments(messageId);
      }
    }

    await ref.read(shareIntakeProvider).markHandled();
    if (mounted) {
      final l10n = context.l10n;
      _snack(
        content.files.isEmpty
            ? l10n.sharedTextAdded
            : l10n.sharedFilesAdded(content.files.length),
      );
    }
    _scheduleAutosave();
  }

  Future<void> _load() async {
    OutgoingMessage? message;
    if (widget.draftId != null) {
      message = await ref
          .read(messageRepositoryProvider)
          .getById(widget.draftId!);
    }
    final settings = await ref.read(settingsRepositoryProvider).get();
    message ??= _seedNewMessage(
      await ref.read(domainRepositoryProvider).getDefault(),
      settings,
    );

    if (!mounted) return;
    final loaded = message;
    setState(() {
      _message = loaded;
      _localPart.text = loaded.localPart;
      _displayName.text = loaded.displayName;
      _subject.text = loaded.subject;
      _plainBody.text = loaded.bodyPlain;
      _replyTo.text = loaded.replyTo ?? '';
      _showCcBcc = loaded.cc.isNotEmpty || loaded.bcc.isNotEmpty;
      _showAdvanced =
          loaded.customHeaders.isNotEmpty ||
          (loaded.replyTo?.isNotEmpty ?? false);
      _loading = false;
    });

    _restoreRichDocument(loaded);
    if (loaded.id != null) await _reloadAttachments(loaded.id!);
  }

  OutgoingMessage _seedNewMessage(MailDomain? domain, AppSettings settings) {
    final blank = OutgoingMessage.blank(
      domain: domain,
      isHtml: settings.composeHtmlByDefault,
    );
    final signature = settings.defaultSignature;
    if (signature == null || signature.trim().isEmpty) return blank;

    final spaced = ['', '', signature].join('\n');
    if (!blank.isHtml) return blank.copyWith(bodyPlain: spaced);
    _quill.document.insert(0, spaced);
    return blank;
  }

  void _restoreRichDocument(OutgoingMessage message) {
    final json = message.bodyDeltaJson;
    if (json == null || json.isEmpty) return;
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List) return;
      _quill.document = Document.fromJson(decoded);
    } catch (_) {
      // Keep plain text fallback if delta JSON is corrupt.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autosaveTimer?.cancel();
    unawaited(_shareSubscription?.cancel());
    _quill.removeListener(_scheduleAutosave);
    unawaited(_persistDraft());
    _quill.dispose();
    _quillFocus.dispose();
    for (final c in [
      _localPart,
      _displayName,
      _subject,
      _plainBody,
      _replyTo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_persistDraft());
    }
  }

  // --------------------------------------------------------------- mutation

  void _update(OutgoingMessage Function(OutgoingMessage) change) {
    final current = _message;
    if (current == null) return;
    setState(() => _message = change(current));
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(
      const Duration(milliseconds: 900),
      () => unawaited(_persistDraft()),
    );
  }

  OutgoingMessage _withBody(OutgoingMessage message) {
    if (!message.isHtml) {
      return message.copyWith(bodyPlain: _plainBody.text, bodyHtml: null);
    }
    final ops = _quill.document.toDelta().toJson().cast<Map<String, dynamic>>();
    return message.copyWith(
      bodyDeltaJson: jsonEncode(ops),
      bodyHtml: BodyConverter.isEmpty(ops) ? null : BodyConverter.toHtml(ops),
      bodyPlain: BodyConverter.toPlainText(ops),
    );
  }

  Future<void> _persistDraft() async {
    final message = _message;
    if (message == null || _finished) return;
    if (message.status != MessageStatus.draft) return;

    final withBody = _withBody(message);
    if (!withBody.hasContent) return;

    final saved = await ref
        .read(messageRepositoryProvider)
        .save(withBody.copyWith(updatedAt: DateTime.now()));
    if (mounted && _message?.id == null) {
      setState(() => _message = withBody.copyWith(id: saved));
    }
  }

  Future<int?> _ensureSaved() async {
    final message = _message;
    if (message == null) return null;
    if (message.id != null) return message.id;

    final id = await ref
        .read(messageRepositoryProvider)
        .save(_withBody(message).copyWith(updatedAt: DateTime.now()));
    if (mounted) setState(() => _message = _message!.copyWith(id: id));
    return id;
  }

  Future<void> _reloadAttachments(int messageId) async {
    final loaded = await ref
        .read(attachmentRepositoryProvider)
        .forMessage(messageId);
    if (mounted) setState(() => _attachments = loaded);
  }

  void _generateRandomAlias() {
    final rng = Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < 8; i++) {
      buffer.write(_aliasChars[rng.nextInt(_aliasChars.length)]);
    }
    final alias = buffer.toString();
    _localPart.text = alias;
    _update((m) => m.copyWith(localPart: alias));
  }

  Future<void> _quickSaveIdentity(MailDomain domain) async {
    final l10n = context.l10n;
    final alias = _localPart.text.trim();
    if (alias.isEmpty) return;

    final nameController = TextEditingController(
      text: _displayName.text.trim().isNotEmpty
          ? _displayName.text.trim()
          : alias,
    );

    final chosenName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.quickSaveIdentityTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$alias@${domain.domain}',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.presetNameField,
                helperText: l10n.presetNameHelper,
              ),
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) Navigator.of(context).pop(v.trim());
              },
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
              final value = nameController.text.trim();
              if (value.isNotEmpty) Navigator.of(context).pop(value);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    nameController.dispose();

    if (chosenName == null || chosenName.isEmpty || !mounted) return;
    final replyTo = _replyTo.text.trim();
    await ref
        .read(domainRepositoryProvider)
        .createPreset(
          domain.id,
          name: chosenName,
          localPart: alias,
          displayName: _displayName.text.trim(),
          replyTo: replyTo.isEmpty ? null : replyTo,
        );
    if (mounted) _snack(l10n.identitySaved);
  }

  void _applyPreset(IdentityPreset preset) {
    _localPart.text = preset.localPart;
    _displayName.text = preset.displayName;
    if (preset.replyTo != null) _replyTo.text = preset.replyTo!;

    // Apply the preset's signature override when the body is still empty.
    final sig = preset.signature;
    final message = _message;
    if (sig != null && sig.trim().isNotEmpty && message != null) {
      final spaced = ['', '', sig].join('\n');
      if (message.isHtml) {
        if (_quill.document.toPlainText().trim().isEmpty) {
          _quill.document = Document()..insert(0, spaced);
        }
      } else if (_plainBody.text.trim().isEmpty) {
        _plainBody.text = spaced;
      }
    }

    _update(
      (m) => m.copyWith(
        localPart: preset.localPart,
        displayName: preset.displayName,
        replyTo: preset.replyTo ?? m.replyTo,
      ),
    );
  }

  void _selectDomain(MailDomain domain) {
    _update((m) {
      var next = m.withDomain(domain);
      if (next.localPart.isEmpty &&
          (domain.defaultLocalPart?.isNotEmpty ?? false)) {
        _localPart.text = domain.defaultLocalPart!;
        next = next.copyWith(localPart: domain.defaultLocalPart);
      }
      if (next.displayName.isEmpty &&
          (domain.defaultDisplayName?.isNotEmpty ?? false)) {
        _displayName.text = domain.defaultDisplayName!;
        next = next.copyWith(displayName: domain.defaultDisplayName);
      }
      return next;
    });
  }

  // ----------------------------------------------------------- body mode

  Future<void> _toggleMode(bool rich) async {
    final message = _message;
    if (message == null || message.isHtml == rich) return;
    final l10n = context.l10n;

    if (!rich) {
      final ops = _quill.document
          .toDelta()
          .toJson()
          .cast<Map<String, dynamic>>();
      final hasFormatting = ops.any(
        (op) => op['attributes'] != null || op['insert'] is! String,
      );
      if (hasFormatting) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.switchToPlainTitle),
            content: Text(l10n.switchToPlainBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.switchAction),
              ),
            ],
          ),
        );
        if (!(confirmed ?? false)) return;
      }
      _plainBody.text = BodyConverter.toPlainText(ops);
    } else if (_plainBody.text.isNotEmpty &&
        _quill.document.toPlainText().trim().isEmpty) {
      _quill.document = Document()..insert(0, _plainBody.text);
    }

    _update((m) => m.copyWith(isHtml: rich));
  }

  // ----------------------------------------------------------- attachments

  Future<void> _pickFiles() async {
    final l10n = context.l10n;
    final messageId = await _ensureSaved();
    if (messageId == null) return;

    final picked = await FilePicker.pickFiles(
      dialogTitle: l10n.attachFiles,
    );
    if (picked.isEmpty) return;

    final repository = ref.read(attachmentRepositoryProvider);
    for (final file in picked) {
      final path = file.path;
      if (path == null) continue;
      await repository.add(
        messageId: messageId,
        source: File(path),
        fileName: file.name,
      );
    }
    await _reloadAttachments(messageId);
    _scheduleAutosave();
  }

  Future<void> _insertInlineImage() async {
    final l10n = context.l10n;
    final messageId = await _ensureSaved();
    if (messageId == null) return;

    final picked = await FilePicker.pickFile(
      dialogTitle: l10n.insertImage,
      type: FileType.image,
    );
    final path = picked?.path;
    if (path == null) return;

    final attachment = await ref
        .read(attachmentRepositoryProvider)
        .add(
          messageId: messageId,
          source: File(path),
          fileName: picked!.name,
          inline: true,
        );

    final index = _quill.selection.baseOffset.clamp(
      0,
      _quill.document.length - 1,
    );
    _quill.document.insert(
      index,
      BlockEmbed.image('cid:${attachment.contentId}'),
    );

    await _reloadAttachments(messageId);
    _scheduleAutosave();
  }

  Future<void> _removeAttachment(MessageAttachment attachment) async {
    await ref.read(attachmentRepositoryProvider).remove(attachment);
    final messageId = _message?.id;
    if (messageId != null) await _reloadAttachments(messageId);
  }

  // ------------------------------------------------------------------ actions

  Future<void> _send() async {
    final message = _message;
    if (message == null || _sending) return;
    final l10n = context.l10n;

    if (message.domainId == null) {
      _snack(l10n.chooseDomainFirst);
      return;
    }
    if (message.localPart.trim().isEmpty) {
      _snack(l10n.enterAliasFirst);
      return;
    }
    if (!message.hasRecipients) {
      _snack(l10n.addRecipientFirst);
      return;
    }

    setState(() => _sending = true);
    final result = await ref
        .read(sendCoordinatorProvider)
        .send(_withBody(message));

    if (!mounted) return;
    setState(() {
      _sending = false;
      _message = result.message;
      _finished = result.outcome.success;
    });

    await showSendResultSheet(
      context: context,
      outcome: result.outcome,
      onDone: () {
        if (!mounted) return;
        if (result.outcome.success) context.go(Routes.sent);
      },
      onKeepInOutbox: result.outcome.isRetryable
          ? () {
              _finished = true;
              if (mounted) context.go(Routes.outbox);
            }
          : null,
    );
  }

  Future<void> _saveDraft() async {
    final l10n = context.l10n;
    await _persistDraft();
    if (!mounted) return;
    _finished = true;
    _snack(l10n.savedToDrafts);
    context.go(Routes.drafts);
  }

  Future<void> _discard() async {
    final l10n = context.l10n;
    final message = _message;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardMessageTitle),
        content: Text(l10n.discardMessageBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    _finished = true;
    if (message?.id != null) {
      await ref.read(messageRepositoryProvider).delete(message!.id!);
    }
    if (mounted) context.go(Routes.compose);
  }

  void _snack(String text) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(text)));

  // -------------------------------------------------------------------- view

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final domainsAsync = ref.watch(domainsProvider);
    final message = _message;

    if (_loading || message == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final domains = domainsAsync.value ?? const <MailDomain>[];
    final selected = domains
        .where((d) => d.id == message.domainId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.draftId == null ? l10n.newMessage : l10n.editDraftTitle,
        ),
        actions: [
          IconButton(
            tooltip: l10n.saveAsDraft,
            icon: const Icon(Icons.save_outlined),
            onPressed: _saveDraft,
          ),
          IconButton(
            tooltip: l10n.discard,
            icon: const Icon(Icons.delete_outline),
            onPressed: _discard,
          ),
        ],
      ),
      body: domains.isEmpty
          ? const _NoDomains()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 104),
              children: [
                FromRow(
                  domains: domains,
                  selectedDomain: selected,
                  localPart: message.localPart,
                  displayName: message.displayName,
                  localPartController: _localPart,
                  displayNameController: _displayName,
                  onDomainChanged: _selectDomain,
                  onLocalPartChanged: (v) =>
                      _update((m) => m.copyWith(localPart: v)),
                  onDisplayNameChanged: (v) =>
                      _update((m) => m.copyWith(displayName: v)),
                  onPresetSelected: _applyPreset,
                  onGenerateRandomAlias: _generateRandomAlias,
                  onQuickSaveIdentity: selected == null
                      ? null
                      : () => _quickSaveIdentity(selected),
                ),

                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.recipientsSection,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        RecipientField(
                          label: l10n.toLabel,
                          addresses: message.to,
                          onChanged: (v) => _update((m) => m.copyWith(to: v)),
                          trailing: TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () =>
                                setState(() => _showCcBcc = !_showCcBcc),
                            child: Text(
                              _showCcBcc ? l10n.hideCcBcc : l10n.showCcBcc,
                            ),
                          ),
                        ),
                        if (_showCcBcc) ...[
                          RecipientField(
                            label: l10n.ccLabel,
                            addresses: message.cc,
                            onChanged: (v) =>
                                _update((m) => m.copyWith(cc: v)),
                          ),
                          RecipientField(
                            label: l10n.bccLabel,
                            addresses: message.bcc,
                            onChanged: (v) =>
                                _update((m) => m.copyWith(bcc: v)),
                          ),
                        ],
                        TextField(
                          controller: _subject,
                          decoration: InputDecoration(
                            filled: false,
                            labelText: l10n.subjectLabel,
                            hintText: l10n.subjectHint,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (v) =>
                              _update((m) => m.copyWith(subject: v)),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                RichBodyEditor(
                  isHtml: message.isHtml,
                  quillController: _quill,
                  plainController: _plainBody,
                  quillFocusNode: _quillFocus,
                  onToggleMode: _toggleMode,
                  attachments: _attachments,
                ),

                const SizedBox(height: 12),

                AttachmentList(
                  attachments: _attachments,
                  warnAboveBytes:
                      ref.watch(settingsProvider).value?.attachmentWarnBytes ??
                      AppSettings.defaultAttachmentWarnBytes,
                  allowInlineImages: message.isHtml,
                  onAddFiles: _pickFiles,
                  onAddInlineImage: _insertInlineImage,
                  onRemove: _removeAttachment,
                ),

                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: _Advanced(
                      expanded: _showAdvanced,
                      onToggle: () =>
                          setState(() => _showAdvanced = !_showAdvanced),
                      children: [
                        const SizedBox(height: 8),
                        TextField(
                          controller: _replyTo,
                          decoration: InputDecoration(
                            labelText: l10n.replyToLabel,
                            helperText: l10n.replyToHelper,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          onChanged: (v) => _update(
                            (m) => m.copyWith(
                              replyTo: v.trim().isEmpty ? null : v,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        CustomHeadersEditor(
                          headers: message.customHeaders,
                          onChanged: (headers) => _update(
                            (m) => m.copyWith(customHeaders: headers),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: domains.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_sending ? l10n.sending : l10n.send),
            ),
    );
  }
}

class _Advanced extends StatelessWidget {
  const _Advanced({
    required this.expanded,
    required this.onToggle,
    required this.children,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.advancedHeadersToggle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
      ],
    );
  }
}

class _NoDomains extends StatelessWidget {
  const _NoDomains();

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
                Icons.alternate_email_rounded,
                size: 48,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noDomainsConfiguredTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noDomainsConfiguredBody,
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
