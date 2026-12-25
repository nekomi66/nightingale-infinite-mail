// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../smtp/connection_tester.dart';
import '../../smtp/smtp_config.dart';
import '../../smtp/smtp_session.dart';
import '../common/protocol_widgets.dart';

/// Opens the connection test as a modal sheet and runs it immediately.
Future<void> showTestConnectionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required SmtpConfig config,
  String? password,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    builder: (context, scrollController) => _TestConnectionView(
      config: config,
      password: password,
      scrollController: scrollController,
    ),
  ),
);

class _TestConnectionView extends ConsumerStatefulWidget {
  const _TestConnectionView({
    required this.config,
    required this.password,
    required this.scrollController,
  });

  final SmtpConfig config;
  final String? password;
  final ScrollController scrollController;

  @override
  ConsumerState<_TestConnectionView> createState() =>
      _TestConnectionViewState();
}

class _TestConnectionViewState extends ConsumerState<_TestConnectionView> {
  final List<SmtpStepResult> _steps = [];
  ConnectionTestReport? _report;
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final report = await ref
        .read(connectionTesterProvider)
        .test(
          widget.config,
          password: widget.password,
          onStep: (step) {
            if (mounted) setState(() => _steps.add(step));
          },
        );
    if (mounted) {
      setState(() {
        _report = report;
        _running = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final report = _report;
    final failureHint = report?.failure == null
        ? null
        : l10n.smtpFailureHint(report!.failure!);

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.testConnection,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (_running)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${widget.config.host}:${widget.config.port} · '
          '${l10n.securityLabel(widget.config.security)}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),

        if (report != null) _Summary(report: report),

        for (final step in _steps) _StepTile(step: step),

        if (report != null && report.cleartextCredentialWarning) ...[
          const SizedBox(height: 12),
          ResultBanner(
            icon: Icons.lock_open,
            tone: ResultTone.warning,
            title: l10n.passwordSentUnencryptedTitle,
            body: l10n.passwordSentUnencryptedBody,
          ),
        ],

        if (failureHint != null) ...[
          const SizedBox(height: 12),
          ResultBanner(
            icon: Icons.info_outline,
            tone: ResultTone.info,
            title: l10n.whatThisMeansTitle,
            body: failureHint,
          ),
        ],

        if (report != null && report.capabilities.isNotEmpty) ...[
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.serverCapabilities),
            subtitle: Text(l10n.capabilitiesCount(report.capabilities.length)),
            children: [
              for (final capability in report.capabilities)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    capability,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
            ],
          ),
        ],

        if (report != null) ...[
          TranscriptExpander(transcript: report.transcript),
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report});

  final ConnectionTestReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (report.success) {
      return ResultBanner(
        icon: Icons.check_circle_outline,
        tone: ResultTone.success,
        title: l10n.connectionSucceededTitle,
        body: l10n.connectionSucceededBody,
      );
    }
    final failure = report.failure;
    return ResultBanner(
      icon: Icons.error_outline,
      tone: ResultTone.error,
      title: l10n.stageFailedTitle(
        failure == null ? l10n.testConnection : l10n.smtpStageLabel(failure.stage),
      ),
      body: failure?.serverResponse?.isNotEmpty ?? false
          ? failure!.serverResponse!
          : failure?.summary ?? l10n.unknownError,
      monospaceBody: failure?.serverResponse?.isNotEmpty ?? false,
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step});

  final SmtpStepResult step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            step.ok ? Icons.check_circle : Icons.cancel,
            size: 20,
            color: step.ok ? scheme.primary : scheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.smtpStageLabel(step.stage),
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      '${step.elapsed.inMilliseconds} ms',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                if (step.serverResponse != null &&
                    step.serverResponse!.isNotEmpty)
                  Text(
                    step.serverResponse!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                if (step.detail != null)
                  Text(step.detail!, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
