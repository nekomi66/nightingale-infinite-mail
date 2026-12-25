// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/validation/rfc5322.dart';
import '../../data/models/enums.dart';
import '../../data/models/mail_domain.dart';
import '../../data/repositories/domain_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../routing/app_router.dart';
import '../../smtp/smtp_config.dart';
import 'test_connection_sheet.dart';

class _SmtpProviderPreset {
  const _SmtpProviderPreset({
    required this.name,
    required this.host,
    required this.port,
    required this.security,
    this.usernameHint,
  });

  final String name;
  final String host;
  final int port;
  final SmtpSecurity security;
  final String? usernameHint;
}

const List<_SmtpProviderPreset> _smtpPresets = [
  _SmtpProviderPreset(
    name: 'Resend',
    host: 'smtp.resend.com',
    port: 465,
    security: SmtpSecurity.implicitTls,
    usernameHint: 'resend',
  ),
  _SmtpProviderPreset(
    name: 'Brevo',
    host: 'smtp-relay.brevo.com',
    port: 587,
    security: SmtpSecurity.starttls,
  ),
  _SmtpProviderPreset(
    name: 'SMTP2GO',
    host: 'mail.smtp2go.com',
    port: 587,
    security: SmtpSecurity.starttls,
  ),
  _SmtpProviderPreset(
    name: 'Mailgun',
    host: 'smtp.mailgun.org',
    port: 587,
    security: SmtpSecurity.starttls,
  ),
  _SmtpProviderPreset(
    name: 'Postmark',
    host: 'smtp.postmarkapp.com',
    port: 587,
    security: SmtpSecurity.starttls,
  ),
  _SmtpProviderPreset(
    name: '腾讯企业邮',
    host: 'smtp.exmail.qq.com',
    port: 465,
    security: SmtpSecurity.implicitTls,
  ),
  _SmtpProviderPreset(
    name: '网易企业邮',
    host: 'smtphz.qiye.163.com',
    port: 465,
    security: SmtpSecurity.implicitTls,
  ),
  _SmtpProviderPreset(
    name: 'QQ 邮箱',
    host: 'smtp.qq.com',
    port: 465,
    security: SmtpSecurity.implicitTls,
  ),
  _SmtpProviderPreset(
    name: '163 邮箱',
    host: 'smtp.163.com',
    port: 465,
    security: SmtpSecurity.implicitTls,
  ),
];

/// Creates or edits a domain.
class DomainEditorScreen extends ConsumerStatefulWidget {
  const DomainEditorScreen({super.key, this.domainId});

  final int? domainId;

  @override
  ConsumerState<DomainEditorScreen> createState() => _DomainEditorScreenState();
}

class _DomainEditorScreenState extends ConsumerState<DomainEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _label = TextEditingController();
  final _domain = TextEditingController();
  final _host = TextEditingController();
  final _port = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _defaultLocalPart = TextEditingController();
  final _defaultDisplayName = TextEditingController();
  final _defaultReplyTo = TextEditingController();
  final _timeout = TextEditingController(text: '30');

  SmtpSecurity _security = SmtpSecurity.starttls;
  SmtpAuthMode _authMode = SmtpAuthMode.auto;
  bool _allowInsecureCertificate = false;
  bool _isDefault = false;
  bool _showAdvanced = false;
  bool _obscurePassword = true;
  bool _portTouched = false;

  MailDomain? _existing;
  bool _loading = true;
  bool _passwordChanged = false;

  bool get _isNew => widget.domainId == null;

  @override
  void initState() {
    super.initState();
    _port.text = _security.defaultPort.toString();
    _password.addListener(() {
      if (!_passwordChanged) setState(() => _passwordChanged = true);
    });
    _load();
  }

  Future<void> _load() async {
    if (_isNew) {
      setState(() => _loading = false);
      return;
    }
    final domain = await ref
        .read(domainRepositoryProvider)
        .getById(widget.domainId!);
    if (!mounted) return;
    if (domain == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _existing = domain;
      _label.text = domain.label;
      _domain.text = domain.domain;
      _host.text = domain.host;
      _port.text = domain.port.toString();
      _username.text = domain.username;
      _defaultLocalPart.text = domain.defaultLocalPart ?? '';
      _defaultDisplayName.text = domain.defaultDisplayName ?? '';
      _defaultReplyTo.text = domain.defaultReplyTo ?? '';
      _timeout.text = domain.timeoutSeconds.toString();
      _security = domain.security;
      _authMode = domain.authMode;
      _allowInsecureCertificate = domain.allowInsecureCertificate;
      _isDefault = domain.isDefault;
      _portTouched = domain.port != domain.security.defaultPort;
      _showAdvanced =
          domain.defaultLocalPart != null ||
          domain.defaultDisplayName != null ||
          domain.defaultReplyTo != null ||
          domain.allowInsecureCertificate;
      _passwordChanged = false;
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _label,
      _domain,
      _host,
      _port,
      _username,
      _password,
      _defaultLocalPart,
      _defaultDisplayName,
      _defaultReplyTo,
      _timeout,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSecurityChanged(SmtpSecurity? value) {
    if (value == null) return;
    setState(() {
      _security = value;
      if (!_portTouched) _port.text = value.defaultPort.toString();
    });
  }

  void _applyProviderPreset(_SmtpProviderPreset preset) {
    setState(() {
      _host.text = preset.host;
      _security = preset.security;
      _port.text = preset.port.toString();
      _portTouched = false;
      if (_username.text.trim().isEmpty && preset.usernameHint != null) {
        _username.text = preset.usernameHint!;
      }
    });
  }

  DomainInput _buildInput() => DomainInput(
    label: _label.text.trim(),
    domain: _domain.text.trim(),
    host: _host.text.trim(),
    port: int.tryParse(_port.text.trim()) ?? _security.defaultPort,
    security: _security,
    authMode: _authMode,
    username: _username.text.trim(),
    allowInsecureCertificate: _allowInsecureCertificate,
    timeoutSeconds: int.tryParse(_timeout.text.trim()) ?? 30,
    defaultLocalPart: _nullIfBlank(_defaultLocalPart.text),
    defaultDisplayName: _nullIfBlank(_defaultDisplayName.text),
    defaultReplyTo: _nullIfBlank(_defaultReplyTo.text),
    isDefault: _isDefault,
  );

  String? _nullIfBlank(String value) =>
      value.trim().isEmpty ? null : value.trim();

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repository = ref.read(domainRepositoryProvider);
    final input = _buildInput();

    if (_isNew) {
      await repository.create(input, password: _password.text);
    } else {
      await repository.update(
        widget.domainId!,
        input,
        changePassword: _passwordChanged,
        password: _password.text,
      );
    }
    if (mounted) context.pop();
  }

  Future<void> _test() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final input = _buildInput();
    final config = SmtpConfig(
      host: input.host,
      port: input.port,
      security: input.security,
      authMode: input.authMode,
      username: input.username,
      clientDomain: input.domain,
      allowInsecureCertificate: input.allowInsecureCertificate,
      timeout: Duration(seconds: input.timeoutSeconds),
    );

    var password = _password.text;
    if (!_passwordChanged && _existing != null) {
      password =
          await ref.read(domainRepositoryProvider).passwordFor(_existing!) ??
          '';
    }

    if (!mounted) return;
    await showTestConnectionSheet(
      context: context,
      ref: ref,
      config: config,
      password: password,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.addDomainTitle : l10n.editDomainTitle),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: l10n.identitiesMenu,
              icon: const Icon(Icons.badge_outlined),
              onPressed: () => context.push(Routes.presets(widget.domainId!)),
            ),
          FilledButton.tonal(
            onPressed: _save,
            child: Text(l10n.save),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 104),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section(l10n.identitySection, Icons.alternate_email),
                    TextFormField(
                      controller: _label,
                      decoration: InputDecoration(
                        labelText: l10n.labelField,
                        helperText: l10n.labelHelper,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? l10n.labelRequired : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _domain,
                      decoration: InputDecoration(
                        labelText: l10n.domainField,
                        prefixText: '@',
                        helperText: l10n.domainHelper,
                      ),
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (value.isEmpty) return l10n.domainRequired;
                        if (!isPlausibleDomain(value)) {
                          return l10n.domainInvalid;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section(l10n.smtpServerSection, Icons.dns_outlined),
                    Text(
                      l10n.quickFillProvider,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final preset in _smtpPresets) ...[
                            ActionChip(
                              label: Text(preset.name),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _applyProviderPreset(preset),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _host,
                      decoration: InputDecoration(
                        labelText: l10n.hostField,
                        hintText: 'smtp.example.com',
                      ),
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? l10n.hostRequired : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SmtpSecurity>(
                      initialValue: _security,
                      decoration: InputDecoration(
                        labelText: l10n.securityField,
                      ),
                      items: [
                        for (final s in SmtpSecurity.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(l10n.securityLabel(s)),
                          ),
                      ],
                      onChanged: _onSecurityChanged,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _port,
                      decoration: InputDecoration(
                        labelText: l10n.portField,
                        helperText: l10n.portHelper(
                          l10n.securityLabel(_security),
                          _security.defaultPort,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _portTouched = true,
                      validator: (v) {
                        final port = int.tryParse((v ?? '').trim());
                        if (port == null || port < 1 || port > 65535) {
                          return l10n.portInvalid;
                        }
                        return null;
                      },
                    ),
                    if (_security == SmtpSecurity.none) ...[
                      const SizedBox(height: 8),
                      _Warning(l10n.unencryptedWarning),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section(l10n.authSection, Icons.key_outlined),
                    Text(
                      l10n.authExplanation,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SmtpAuthMode>(
                      initialValue: _authMode,
                      decoration: InputDecoration(
                        labelText: l10n.authMethodField,
                      ),
                      items: [
                        for (final a in SmtpAuthMode.values)
                          DropdownMenuItem(
                            value: a,
                            child: Text(l10n.authModeLabel(a)),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => _authMode = v ?? _authMode),
                    ),
                    if (_authMode != SmtpAuthMode.none) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _username,
                        decoration: InputDecoration(
                          labelText: l10n.usernameField,
                        ),
                        autocorrect: false,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        decoration: InputDecoration(
                          labelText: l10n.passwordField,
                          helperText: _isNew
                              ? l10n.passwordHelperNew
                              : (_passwordChanged
                                    ? l10n.passwordHelperChanged
                                    : l10n.passwordHelperKeep),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? l10n.showPassword
                                : l10n.hidePassword,
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        obscureText: _obscurePassword,
                        autocorrect: false,
                        enableSuggestions: false,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isDefault,
                      onChanged: (v) => setState(() => _isDefault = v),
                      title: Text(l10n.defaultDomainToggle),
                      subtitle: Text(l10n.defaultDomainSubtitle),
                    ),
                    const Divider(height: 8),
                    _AdvancedSection(
                      expanded: _showAdvanced,
                      onToggle: () =>
                          setState(() => _showAdvanced = !_showAdvanced),
                      children: [
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _defaultLocalPart,
                          decoration: InputDecoration(
                            labelText: l10n.defaultAliasField,
                            helperText: l10n.defaultAliasHelper,
                          ),
                          autocorrect: false,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _defaultDisplayName,
                          decoration: InputDecoration(
                            labelText: l10n.defaultDisplayNameField,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _defaultReplyTo,
                          decoration: InputDecoration(
                            labelText: l10n.defaultReplyToField,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _timeout,
                          decoration: InputDecoration(
                            labelText: l10n.timeoutField,
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _allowInsecureCertificate,
                          onChanged: (v) =>
                              setState(() => _allowInsecureCertificate = v),
                          title: Text(l10n.allowInvalidCertTitle),
                          subtitle: Text(l10n.allowInvalidCertSubtitle),
                        ),
                        if (_allowInsecureCertificate)
                          _Warning(l10n.allowInvalidCertWarning),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _test,
        icon: const Icon(Icons.network_check),
        label: Text(l10n.testConnection),
      ),
    );
  }

  Widget _section(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _AdvancedSection extends StatelessWidget {
  const _AdvancedSection({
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
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.advancedOptions,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
        if (expanded) ...children,
      ],
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber, color: scheme.onErrorContainer, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
