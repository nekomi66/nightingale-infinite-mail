// Manymail - Many addresses, one app.
// Copyright (C) 2026 Bunny Pranav
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This file is part of Manymail, distributed under the GNU General Public
// License v3 or later. See the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/header_policy.dart';
import '../core/validation/rfc5322.dart';
import '../data/models/enums.dart';
import '../data/ui_preferences.dart';
import '../features/settings/export_import/config_export.dart';
import '../smtp/send_service.dart';
import '../smtp/smtp_failure.dart';

/// Application localizations supporting Simplified Chinese (`zh`) and English (`en`).
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  bool get isZh => locale.languageCode == 'zh';

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('zh', 'CN'),
    Locale('zh'),
    Locale('en'),
  ];

  static AppLocalizations of(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return l10n ?? const AppLocalizations(Locale('en'));
  }

  String _t(String zh, String en) => isZh ? zh : en;

  // ------------------------------------------------------------------ Common
  String get appTitle => 'Nightingale Infinite Mail';
  String get appTagline => _t('一个应用，无限发件别名', 'Many addresses, one app');
  String get cancel => _t('取消', 'Cancel');
  String get save => _t('保存', 'Save');
  String get delete => _t('删除', 'Delete');
  String get edit => _t('编辑', 'Edit');
  String get done => _t('完成', 'Done');
  String get copy => _t('复制', 'Copy');
  String get copied => _t('已复制到剪贴板', 'Copied to clipboard');
  String get remove => _t('移除', 'Remove');
  String get continueLabel => _t('继续', 'Continue');
  String get clear => _t('清空', 'Clear');
  String get undo => _t('撤销', 'Undo');
  String get retry => _t('重试', 'Retry');
  String get noSubject => _t('(无主题)', '(no subject)');
  String get emptyBody => _t('(无正文)', '(empty)');
  String get noRecipients => _t('无收件人', 'No recipients');
  String get unknownError => _t('未知错误。', 'Unknown error.');

  // -------------------------------------------------------------- Navigation
  String get navWrite => _t('写邮件', 'Write');
  String get navDrafts => _t('草稿', 'Drafts');
  String get navOutbox => _t('发件箱', 'Outbox');
  String get navQueue => _t('草稿/待发', 'Queue');
  String get navSent => _t('已发送', 'Sent');
  String get navDomains => _t('域名', 'Domains');
  String get navSettings => _t('设置', 'Settings');

  // ----------------------------------------------------------------- Compose
  String get newMessage => _t('写新邮件', 'New message');
  String get editDraftTitle => _t('编辑草稿', 'Edit draft');
  String get saveAsDraft => _t('存为草稿', 'Save as draft');
  String get discard => _t('丢弃', 'Discard');
  String get discardMessageTitle => _t('丢弃这封邮件？', 'Discard this message?');
  String get discardMessageBody => _t('丢弃后将不会保留此草稿。', 'It will not be saved.');
  String get savedToDrafts => _t('已保存到草稿箱', 'Saved to drafts');
  String get send => _t('发送', 'Send');
  String get sending => _t('正在发送…', 'Sending…');
  String get chooseDomainFirst => _t('请先选择一个发件域名。', 'Choose a domain to send from.');
  String get enterAliasFirst => _t('请输入发件人别名（@ 之前的部分）。', 'Enter a sender alias before @.');
  String get addRecipientFirst => _t('请至少添加一位收件人。', 'Add at least one recipient.');
  String get sharedTextAdded => _t('已添加分享的文本', 'Shared text added');
  String sharedFilesAdded(int count) => isZh
      ? '已添加 $count 个分享的文件'
      : 'Added $count shared file${count == 1 ? '' : 's'}';

  String get fromSection => _t('发件身份', 'From');
  String get domainLabel => _t('发件域名', 'Domain');
  String get addressLabel => _t('发件别名', 'Alias');
  String get addressHint => _t('如 billing、support', 'e.g. billing');
  String get displayNameLabel => _t('显示名称', 'Display name');
  String get displayNameHint => _t('收件人看到的称呼（可选）', 'Optional sender name');
  String get generateRandomAlias => _t('随机生成别名', 'Generate random alias');
  String get saveAsIdentity => _t('存为常用身份', 'Save as identity');
  String get quickSaveIdentityTitle => _t('保存为常用身份', 'Save as identity preset');
  String get identitySaved => _t('已保存为常用身份', 'Saved as identity preset');
  String get manageIdentities => _t('管理身份', 'Manage');
  String get newIdentityShort => _t('新建身份', 'New');
  String get recipientsWillSee => _t('收件人将看到的发件人', 'Recipients will see');
  String get tapToCopyAddress => _t('点击复制地址', 'Tap to copy');
  String get chooseDomainPlaceholder => _t('请先选择域名', 'Choose a domain');

  String get recipientsSection => _t('收件人与主题', 'Recipients & Subject');
  String get toLabel => _t('收件人', 'To');
  String get ccLabel => _t('抄送', 'Cc');
  String get bccLabel => _t('密送', 'Bcc');
  String get showCcBcc => _t('抄送/密送', 'Cc/Bcc');
  String get hideCcBcc => _t('收起抄送/密送', 'Hide Cc/Bcc');
  String get subjectLabel => _t('主题', 'Subject');
  String get subjectHint => _t('输入邮件主题', 'Enter email subject');
  String get invalidAddressTooltip =>
      _t('该地址格式看起来不太正确', 'This does not look like a valid address');

  String get messageLabel => _t('正文', 'Message');
  String get richMode => _t('富文本', 'Rich');
  String get plainMode => _t('纯文本', 'Plain');
  String get writeMessageHint => _t('在这里撰写邮件正文…', 'Write your message…');
  String get switchToPlainTitle => _t('切换为纯文本？', 'Switch to plain text?');
  String get switchToPlainBody => _t(
    '排版格式、链接和内嵌图片将被移除，文字内容会保留。',
    'Formatting, links and inline images will be dropped. The text itself is kept.',
  );
  String get switchAction => _t('切换', 'Switch');

  String get attachmentsLabel => _t('附件', 'Attachments');
  String get inlineBadge => _t('内嵌', 'inline');
  String get attachFiles => _t('添加附件', 'Attach files');
  String get insertImage => _t('插入图片', 'Insert image');
  String largeAttachmentsWarning(String total, String limit) => isZh
      ? '当前附件总计 $total。许多邮件服务器会拒收超过 $limit 的邮件，可能导致退信。'
      : 'These attachments total $total. Many servers refuse messages above $limit, so this one may bounce.';
  String inlineImagePlaceholder(String ref) =>
      isZh ? '内嵌图片 · $ref' : 'Inline image · $ref';

  String get advancedHeadersToggle =>
      _t('回复地址与自定义邮件头', 'Reply-To and custom headers');
  String get replyToLabel => _t('回复地址 (Reply-To)', 'Reply-To');
  String get replyToHelper =>
      _t('收件人点击回复时默认发往此地址', 'Where replies should go instead');
  String get headerNameLabel => _t('邮件头名称', 'Header');
  String get headerValueLabel => _t('值', 'Value');
  String get addHeaderTooltip => _t('添加邮件头', 'Add header');
  String get headerValueRequired => _t('请填写邮件头的值。', 'Give the header a value.');
  String get customHeadersHelper => _t(
    '支持 X-*、In-Reply-To、References、List-Unsubscribe 和 Sender 等字段。From、To、Subject、Date 和 Content-* 由系统自动生成。',
    'X-* headers, In-Reply-To, References, List-Unsubscribe and Sender are all fine. From, To, Subject, Date and Content-* are built by the mailer.',
  );

  String get noDomainsConfiguredTitle => _t('尚未配置发件域名', 'No domains configured');
  String get noDomainsConfiguredBody => _t(
    '请先添加一个自有域名及其 SMTP 发件服务器，之后即可使用任意别名自由发信。',
    'Add a domain and its SMTP server before writing a message.',
  );
  String get addDomain => _t('添加域名', 'Add domain');

  // ------------------------------------------------------------- Send Result
  String get serverAcceptedTitle => _t('服务器已接收邮件', 'The server accepted the message');
  String get acceptedPartialTitle => _t('部分收件人已接收', 'Accepted for some recipients');
  String get deliveredToServer => _t('已投递至邮件服务器。', 'Delivered to the server.');
  String stageFailedTitle(String stage) => isZh ? '$stage阶段失败' : '$stage failed';
  String get serverRefusedSenderTitle =>
      _t('服务器拒绝了此发件人地址', 'The server refused this sender address');
  String get whatThisMeansTitle => _t('常见原因说明', 'What this usually means');
  String get refusedRecipientsTitle => _t('被拒收的收件人', 'Refused recipients');
  String get keepInOutbox => _t('保留在发件箱', 'Keep in outbox');
  String get backToMessage => _t('返回编辑', 'Back to message');
  String get rawTranscriptTitle => _t('原始 SMTP 通信日志', 'Raw SMTP transcript');
  String get credentialsRedacted => _t('密码凭据已自动脱敏', 'Credentials are redacted');
  String get transcriptCopied => _t('已复制通信日志', 'Transcript copied');
  String get nothingCaptured => _t('(无捕获内容)', '(nothing captured)');

  // ----------------------------------------------------------------- Domains
  String get domainsTitle => _t('域名与服务器', 'Domains');
  String get defaultBadge => _t('默认', 'Default');
  String get cleartextWarningShort =>
      _t('凭据将以明文传输（不安全）', 'Credentials would be sent unencrypted');
  String get identitiesMenu => _t('常用身份', 'Identities');
  String get duplicateMenu => _t('复制一份', 'Duplicate');
  String get makeDefaultMenu => _t('设为默认', 'Make default');
  String deleteDomainTitle(String label) =>
      isZh ? '删除「$label」？' : 'Delete "$label"?';
  String get deleteDomainBody => _t(
    '该域名下保存的常用身份及 SMTP 密码也将一并删除。',
    'Its saved identities and stored password will be deleted too.',
  );
  String deleteDomainReferencing(int count) => isZh
      ? '有 $count 封邮件（草稿、发件箱或已发送记录）关联了此域名。它们会被保留，但无法再通过此域名发送。'
      : '$count message${count == 1 ? '' : 's'} (drafts, outbox or sent) reference this domain. They will be kept, but will no longer be able to send.';
  String get noDomainsYetTitle => _t('还没有配置任何域名', 'No domains yet');
  String get noDomainsYetBody => _t(
    '配置一次你的域名和 SMTP 服务器后，每次写邮件时都可以自由输入 @ 前的任意别名和显示名称。',
    'Add a domain and its SMTP server. You choose the address before the @ separately, every time you write a message.',
  );
  String couldNotLoadDomains(Object error) =>
      isZh ? '无法加载域名列表。\n\n$error' : 'Could not load domains.\n\n$error';

  String get addDomainTitle => _t('添加域名', 'Add domain');
  String get editDomainTitle => _t('编辑域名', 'Edit domain');
  String get identitySection => _t('域名信息', 'Identity');
  String get labelField => _t('备注名称', 'Label');
  String get labelHelper => _t('显示在写信页面中，例如「个人主域名」', 'Shown in the composer, e.g. "example main"');
  String get labelRequired => _t('请输入域名备注名称', 'Give this domain a name');
  String get domainField => _t('域名', 'Domain');
  String get domainHelper => _t('用于组合发件人地址（@ 之后的部分）', 'Used to build the From address');
  String get domainRequired => _t('请输入域名', 'Enter a domain');
  String get domainInvalid => _t('这看起来不是一个有效的域名', 'That does not look like a domain');

  String get smtpServerSection => _t('SMTP 发件服务器', 'SMTP server');
  String get quickFillProvider => _t('常用发件服务商快捷填充', 'Quick-fill common SMTP providers');
  String get hostField => _t('服务器地址 (Host)', 'Host');
  String get hostRequired => _t('请输入 SMTP 服务器地址', 'Enter the SMTP host');
  String get securityField => _t('加密方式', 'Security');
  String get portField => _t('端口', 'Port');
  String portHelper(String securityLabel, int defaultPort) =>
      isZh ? '$securityLabel 常用端口：$defaultPort' : 'Default for $securityLabel: $defaultPort';
  String get portInvalid => _t('请输入 1 到 65535 之间的端口号', 'Enter a port between 1 and 65535');
  String get unencryptedWarning => _t(
    '当前连接未加密，发送的所有内容（包括密码）都将以明文传输。',
    'This connection is not encrypted. Anything sent over it, including your password, travels in the clear.',
  );

  String get authSection => _t('身份认证', 'Authentication');
  String get authExplanation => _t(
    '此账号密码仅用于登录 SMTP 服务器，不会限制你发信时使用的发件人别名。',
    'These credentials authenticate the connection only. They do not limit which address you can send from.',
  );
  String get authMethodField => _t('认证方式', 'Method');
  String get usernameField => _t('用户名', 'Username');
  String get passwordField => _t('密码 / 授权码', 'Password');
  String get passwordHelperNew =>
      _t('仅保存在系统密钥库中，绝不写入数据库', 'Stored in the Android Keystore, never in the database');
  String get passwordHelperChanged => _t('保存时将更新为新密码', 'Will be replaced on save');
  String get passwordHelperKeep => _t('留空则保留当前已保存的密码', 'Leave blank to keep the saved password');
  String get showPassword => _t('显示密码', 'Show password');
  String get hidePassword => _t('隐藏密码', 'Hide password');

  String get defaultDomainToggle => _t('设为默认域名', 'Default domain');
  String get defaultDomainSubtitle => _t('新建邮件时自动选中此域名', 'Preselected when writing a message');
  String get advancedOptions => _t('高级选项', 'Advanced');
  String get defaultAliasField => _t('默认别名（可选）', 'Default alias');
  String get defaultAliasHelper =>
      _t('写信时自动预填，随时可自由修改', 'Prefilled into the composer; always editable there');
  String get defaultDisplayNameField => _t('默认显示名称（可选）', 'Default display name');
  String get defaultReplyToField => _t('默认回复地址（可选）', 'Default Reply-To');
  String get timeoutField => _t('连接超时（秒）', 'Connection timeout (seconds)');
  String get allowInvalidCertTitle => _t('允许无效或自签名证书', 'Allow invalid certificates');
  String get allowInvalidCertSubtitle => _t(
    '接受过期、自签名或域名不匹配的证书。开启后将失去 TLS 防中间人劫持保护。',
    'Accepts expired, self-signed or mismatched certificates. This removes the protection TLS provides against an intercepted connection.',
  );
  String get allowInvalidCertWarning => _t(
    '开启此项后，应用无法区分真实服务器与伪造服务器。',
    'With this on, the app cannot tell the real server from one impersonating it.',
  );
  String get testConnection => _t('测试连接', 'Test connection');

  // --------------------------------------------------------- Test Connection
  String get connectionSucceededTitle => _t('连接测试成功', 'Connection succeeded');
  String get connectionSucceededBody => _t(
    '服务器已接受连接和当前认证凭据，未发送任何实际邮件。',
    'The server accepted the connection and these credentials. No message was sent.',
  );
  String get passwordSentUnencryptedTitle =>
      _t('密码以明文方式发送', 'Password sent unencrypted');
  String get passwordSentUnencryptedBody => _t(
    '服务器在无 TLS 加密的连接上接受了凭据，网络路径中的窃听者可以读取密码。',
    'This server accepted credentials over a connection with no TLS. Anyone on the network path could read them.',
  );
  String get serverCapabilities => _t('服务器支持的扩展能力', 'Server capabilities');
  String capabilitiesCount(int count) =>
      isZh ? '共声明 $count 项能力' : '$count advertised';

  // ----------------------------------------------------------------- Presets
  String get identitiesTitle => _t('常用身份', 'Identities');
  String get addIdentity => _t('新建身份', 'Add identity');
  String get newIdentityTitle => _t('新建常用身份', 'New identity');
  String get editIdentityTitle => _t('编辑常用身份', 'Edit identity');
  String get presetNameField => _t('身份标签', 'Preset name');
  String get presetNameHelper =>
      _t('显示在写信页快捷按钮上，例如「账单」「客服」', 'Shown on the quick-pick chip, e.g. "Billing"');
  String get presetNameRequired => _t('请输入身份标签名称', 'Give the preset a name');
  String get aliasRequired => _t('请输入发件别名', 'Enter an alias');
  String get replyToOptionalField => _t('回复地址（可选）', 'Reply-To (optional)');
  String get signatureOverrideField => _t('专属签名（可选）', 'Signature override (optional)');
  String get signatureOverrideHelper =>
      _t('使用此身份时替换全局默认签名', 'Replaces the default signature for this identity');
  String get fromWillRead => _t('发件人预览', 'From will read');
  String get noSavedIdentities => _t(
    '还没有保存的常用身份。\n\n常用身份可以帮你一键填充别名、显示名称和签名；当然，写信时你依然可以随时输入任意新别名。',
    'No saved identities.\n\nIdentities are shortcuts that fill in the address and display name when you write a message. You can always type something different instead.',
  );

  // ---------------------------------------------------------- Drafts & Outbox
  String get draftsTitle => _t('草稿箱', 'Drafts');
  String get outboxTitle => _t('发件箱', 'Outbox');
  String get queueTitle => _t('草稿与待发', 'Drafts & Outbox');
  String get draftDeleted => _t('草稿已删除', 'Draft deleted');
  String get noDraftsTitle => _t('暂无草稿', 'No drafts');
  String get noDraftsBody => _t(
    '你开始撰写的邮件会自动保存在这里，切换页面也不会丢失。',
    'Anything you start writing is saved here automatically.',
  );
  String toRecipientSummary(String summary) => isZh ? '收件人：$summary' : 'to $summary';

  String get outboxEmptyTitle => _t('发件箱为空', 'Outbox is empty');
  String get outboxEmptyBody => _t(
    '发送失败或等待重试的邮件会暂存在这里，不会丢失。',
    'Messages that could not be sent wait here instead of being lost.',
  );
  String get serverSaidTitle => _t('服务器返回信息', 'The server said');
  String get lastAttemptFailedTitle => _t('上次尝试失败', 'Last attempt failed');
  String get retryNow => _t('立即重试', 'Retry now');
  String get cancelMoveToDrafts => _t('取消发送并移回草稿箱', 'Cancel and move to drafts');
  String get sentSuccessShort => _t('发送成功', 'Sent');
  String get stillFailing => _t('仍然发送失败', 'Still failing');
  String attemptCount(int count) =>
      isZh ? '已尝试 $count 次' : '$count attempt${count == 1 ? '' : 's'}';
  String get autoRetryStopped =>
      _t('已停止自动重试，请手动重试', 'Automatic retrying has stopped — retry manually');
  String get sendWhenConnected =>
      _t('网络恢复后将自动发送', 'Will be sent as soon as there is a connection');
  String get dueNow => _t('即将重试', 'Due now');
  String nextAttemptIn(String delay) =>
      isZh ? '将在 $delay 后重试' : 'Next attempt in $delay';

  // -------------------------------------------------------------------- Sent
  String get sentTitle => _t('已发送', 'Sent');
  String get clearSentLog => _t('清空已发送记录', 'Clear sent log');
  String get searchSentHint =>
      _t('搜索发件人、收件人、主题或正文', 'Search sender, recipient, subject or body');
  String get clearSentTitle => _t('清空已发送记录？', 'Clear the sent log?');
  String get clearSentBody => _t(
    '这将删除本机保存的所有发送记录，不会撤回已经发出的邮件。',
    'This deletes every record on this device. It does not recall any message that was already delivered.',
  );
  String get nothingMatches => _t('没有找到匹配的记录', 'Nothing matches');
  String get nothingSentYet => _t('还没有发送过邮件', 'Nothing sent yet');
  String get nothingSentBody => _t(
    '你发出的每封邮件都会记录在这里，并清晰展示当时使用的发件别名。',
    'Messages you send are recorded here, with the address each one was sent from.',
  );
  String get writeAMessage => _t('写一封邮件', 'Write a message');
  String get bccNote => _t(
    '仅通过 SMTP 信封投递，不会出现在邮件头中。',
    'Delivered through the envelope only — never in the headers.',
  );
  String get sentTimeLabel => _t('发送时间', 'Sent');
  String get serverLabel => _t('发件服务器', 'Server');
  String get serverResponseLabel => _t('服务器响应', 'Server response');
  String get duplicateAsDraft => _t('复制为草稿', 'Duplicate');
  String get resendLabel => _t('再次发送', 'Resend');
  String get deleteEntry => _t('删除此条记录', 'Delete this entry');

  // ---------------------------------------------------------------- Settings
  String get settingsTitle => _t('设置', 'Settings');
  String get appearanceSection => _t('外观与语言', 'Appearance & Language');
  String get languageTitle => _t('界面语言', 'Language');
  String get themeTitle => _t('外观主题', 'Theme');
  String get themeSystem => _t('跟随系统', 'System default');
  String get themeLight => _t('浅色模式', 'Light');
  String get themeDark => _t('深色模式', 'Dark');
  String localeOptionLabel(AppLocaleOption opt) => switch (opt) {
    AppLocaleOption.zh => '简体中文',
    AppLocaleOption.en => 'English',
    AppLocaleOption.system => _t('跟随系统', 'System default'),
  };

  String get composingSection => _t('写信偏好', 'Composing');
  String get defaultDomainSetting => _t('默认发件域名', 'Default domain');
  String firstConfigured(String label) =>
      isZh ? '$label（首个配置的域名）' : '$label (first configured)';
  String get startRichTextTitle => _t('默认使用富文本编辑器', 'Start new messages in rich text');
  String get startRichTextSubtitle => _t(
    '关闭后默认仅写纯文本，不生成 HTML 内容',
    'Off writes plain text only, with no HTML part',
  );
  String get signatureTitle => _t('默认签名', 'Signature');
  String get signatureNone => _t('未设置', 'None');
  String get signatureHelper =>
      _t('新建邮件时自动插入，发送前可自由编辑', 'Added to new messages, and editable there');

  String get attachmentsHistorySection => _t('附件与记录', 'Attachments and history');
  String get warnAboveTitle => _t('大附件提醒阈值', 'Warn above');
  String attachmentsThresholdSubtitle(String size) =>
      isZh ? '附件总大小超过 $size 时提醒' : '$size of attachments';
  String get keepSentAttachmentsTitle =>
      _t('发送后保留附件原文件', 'Keep attachment files after sending');
  String get keepSentAttachmentsSubtitle => _t(
    '关闭后已发送记录中仅保留文件名、大小和类型',
    'Off keeps only names, sizes and types in the sent log',
  );
  String get keepSentHistoryTitle => _t('已发送记录保留时长', 'Keep sent history');
  String get keepForever => _t('永久保留', 'Forever');
  String keepForDays(int days) => isZh ? '保留 $days 天' : 'For $days days';
  String get retentionOptionForever => _t('永久保留', 'Keep forever');
  String get retentionOption30 => _t('30 天', '30 days');
  String get retentionOption90 => _t('90 天', '90 days');
  String get retentionOption365 => _t('1 年', 'One year');
  String prunedSentMessages(int count) => isZh
      ? '已清理 $count 条过期发送记录'
      : 'Removed $count older sent message${count == 1 ? '' : 's'}';

  String get securitySection => _t('安全与隐私', 'Security');
  String get lockAppTitle => _t('应用锁', 'Lock the app');
  String get lockAppSubtitle => _t(
    '打开 Nightingale Infinite Mail 时需要生物识别或设备锁屏密码验证',
    'Ask for biometrics or your device PIN when opening Nightingale Infinite Mail',
  );

  String get backupSection => _t('备份与迁移', 'Backup');
  String get exportEncryptedTitle => _t('加密导出配置', 'Export, encrypted');
  String get exportEncryptedSubtitle => _t(
    '包含域名、常用身份和 SMTP 密码，使用你设置的口令加密保护',
    'Domains, identities and SMTP passwords, sealed with a passphrase you choose',
  );
  String get exportPlainTitle => _t('明文导出配置（不含密码）', 'Export, unencrypted');
  String get exportPlainSubtitle => _t(
    '人类可读的 JSON 文件，不包含任何 SMTP 密码',
    'Readable file with passwords left out entirely',
  );
  String get importConfigTitle => _t('导入配置', 'Import configuration');
  String get choosePassphraseTitle => _t('设置加密口令', 'Choose a passphrase');
  String get choosePassphraseBody => _t(
    '导出文件将使用此口令加密。忘记口令将无法恢复文件。',
    'The export is encrypted with this passphrase. There is no way to recover the file without it.',
  );
  String get encrypting => _t('正在加密…', 'Encrypting…');
  String get exportCancelled => _t('已取消导出，未写入任何文件。', 'Export cancelled. Nothing was written.');
  String exportFailed(Object err) => isZh ? '导出失败：$err' : 'Export failed: $err';
  String get exportPlainConfirmTitle => _t('确认不加密导出？', 'Export without encryption?');
  String get exportPlainConfirmBody => _t(
    '明文文件可被其他应用读取，因此不会包含任何 SMTP 密码。导入后需要重新输入各域名的密码。',
    'The file will be readable by anything that can reach it, so SMTP passwords are left out of it entirely. After importing you will need to enter each password again.\n\nThe file says so too, in case you find it later.',
  );
  String get exportWithoutPasswords => _t('导出（不含密码）', 'Export without passwords');
  String get saveConfigDialogTitle =>
      _t('保存 Nightingale Infinite Mail 配置', 'Save Nightingale Infinite Mail configuration');
  String get encryptedExportSaved => _t('加密配置已保存', 'Encrypted export saved');
  String get plainExportSaved => _t('配置文件已保存', 'Export saved');
  String get passwordsNotIncluded => _t('文件中未包含密码。', 'Passwords were not included.');
  String get importDialogTitle => _t('导入配置', 'Import');
  String get passphraseTitle => _t('输入解密口令', 'Passphrase');
  String get fileIsEncrypted => _t('该备份文件已加密，请输入口令。', 'This file is encrypted.');
  String get passphraseLabel => _t('口令', 'Passphrase');
  String get repeatPassphraseLabel => _t('再次输入口令', 'Repeat passphrase');
  String get passphraseRequired => _t('请输入口令。', 'Enter a passphrase.');
  String get passphraseMismatch => _t('两次输入的口令不一致。', 'The two do not match.');
  String importDomainsConfirmTitle(int count) => isZh
      ? '导入 $count 个域名配置？'
      : 'Import $count domain${count == 1 ? '' : 's'}?';
  String get importNoPasswordsNotice => _t(
    '此文件不包含密码，导入后请分别为各域名重新填写密码。',
    'This file has no passwords in it. You will need to enter each one after importing.',
  );
  String importedDomains(int count) => isZh
      ? '成功导入 $count 个域名'
      : 'Imported $count domain${count == 1 ? '' : 's'}';

  String get aboutSection => _t('关于', 'About');
  String versionLine(String version) =>
      isZh ? '$appTagline · 版本 $version' : '$appTagline · version $version';
  String get developerTitle => _t('开发者与维护者', 'Developer & Maintainer');
  String developerSubtitle(
    String maintainer,
    String maintainerUrl,
    String upstreamAuthor,
    String upstreamName,
  ) => isZh
      ? '$maintainer ($maintainerUrl)\n基于 $upstreamAuthor 开发的开源项目 $upstreamName（GPL-3.0-or-later）修改与维护。'
      : '$maintainer ($maintainerUrl)\nModified and maintained from $upstreamName by $upstreamAuthor (GPL-3.0-or-later).';
  String get licenceTitle => _t('开源协议', 'Licence');
  String licenceSubtitle(String licenseName, String copyright) => isZh
      ? '$licenseName\n$copyright\n\n本软件为自由软件，按原样提供，不附带任何担保；你可以根据 GPL 协议自由使用、修改和再分发。'
      : '$licenseName\n$copyright\n\nThis program comes with ABSOLUTELY NO WARRANTY. It is free software, and you are welcome to redistribute it under the terms of the GPL.';
  String get openSourceLicencesTitle => _t('开源许可详情', 'Open source licences');
  String get openSourceLicencesSubtitle => _t(
    '查看完整 GPL 协议全文及所有内置依赖库许可证',
    'The full GPL text, and the licence of every bundled package',
  );
  String get sourceCodeTitle => _t('源代码仓库', 'Source code');
  String sourceCodeSubtitle(String url, String upstreamUrl) => isZh
      ? '$url\n上游原项目：$upstreamUrl\n\n根据 GPL 协议，你有权获取本版本的完整源代码并自行构建验证。'
      : '$url\nUpstream: $upstreamUrl\n\nThe GPL entitles you to the complete source of the version you are running. Build it yourself and compare.';
  String get privacyTitle => _t('隐私承诺', 'Privacy');
  String get privacySubtitle => _t(
    '零统计、零遥测、零崩溃上报。本应用仅连接你自己配置的 SMTP 服务器，所有数据均保存在本机。',
    'No analytics, no telemetry, no crash reporting. The app connects to the SMTP servers you configure and nothing else. Everything it knows is stored on this device.',
  );
  String get passwordsTitle => _t('密码安全', 'Passwords');
  String get passwordsSubtitle => _t(
    'SMTP 密码安全存储在系统安全密钥库中，绝不写入应用数据库，且所有协议日志都会自动脱敏。',
    'SMTP passwords are kept in the platform secure keystore, never in the app database, and are redacted from every protocol transcript.',
  );

  // ---------------------------------------------------------------- LockGate
  String get unlockReason =>
      _t('验证身份以解锁 Nightingale Infinite Mail', 'Unlock Nightingale Infinite Mail');
  String get notUnlocked => _t('未完成解锁。', 'Not unlocked.');
  String authDeviceError(Object err) =>
      isZh ? '此设备无法完成身份验证：$err' : 'This device could not authenticate: $err';
  String get appLockedTitle =>
      _t('Nightingale Infinite Mail 已锁定', 'Nightingale Infinite Mail is locked');
  String get unlockButton => _t('解锁', 'Unlock');

  // -------------------------------------------------------- Enum & Helpers
  String securityLabel(SmtpSecurity s) => switch (s) {
    SmtpSecurity.none => _t('不加密（不安全）', 'None (insecure)'),
    SmtpSecurity.starttls => 'STARTTLS',
    SmtpSecurity.implicitTls => _t('隐式 TLS (SSL/SMTPS)', 'Implicit TLS (SSL)'),
  };

  String authModeLabel(SmtpAuthMode a) => switch (a) {
    SmtpAuthMode.auto => _t('自动检测', 'Auto-detect'),
    SmtpAuthMode.none => _t('无需认证', 'No authentication'),
    SmtpAuthMode.plain => 'PLAIN',
    SmtpAuthMode.login => 'LOGIN',
    SmtpAuthMode.cramMd5 => 'CRAM-MD5',
  };

  String messageStatusLabel(MessageStatus status) => switch (status) {
    MessageStatus.draft => _t('草稿', 'Draft'),
    MessageStatus.queued => _t('等待发送', 'Queued'),
    MessageStatus.sending => _t('发送中', 'Sending'),
    MessageStatus.sent => _t('已发送', 'Sent'),
    MessageStatus.failed => _t('发送失败', 'Failed'),
  };

  String smtpStageLabel(SmtpStage stage) => switch (stage) {
    SmtpStage.connect => _t('建立连接', 'Connect'),
    SmtpStage.greeting => _t('服务器问候', 'Server greeting'),
    SmtpStage.ehlo => 'EHLO',
    SmtpStage.startTls => 'STARTTLS',
    SmtpStage.authenticate => _t('身份认证', 'Authentication'),
    SmtpStage.envelopeSender => _t('发件人 (MAIL FROM)', 'Sender (MAIL FROM)'),
    SmtpStage.recipient => _t('收件人 (RCPT TO)', 'Recipient (RCPT TO)'),
    SmtpStage.data => _t('邮件正文传输', 'Message data'),
    SmtpStage.quit => _t('断开连接', 'Disconnect'),
  };

  String? smtpFailureHint(SmtpFailure failure) {
    if (failure.isSenderRejection) {
      return _t(
        '大多数 SMTP 服务器只允许使用与登录账号匹配或已授权的发件别名。Manymail 已原样提交你输入的发件地址，这是服务器主动拒绝的。请在邮件服务商后台放行该别名/泛解析发信，或更换支持任意发件人的 SMTP 中继服务。',
        failure.hint ?? '',
      );
    }
    if (failure.stage == SmtpStage.authenticate &&
        failure.kind == SmtpFailureKind.permanent) {
      return _t(
        '服务器拒绝了当前的账号或密码。请检查用户名和密码，或确认该邮箱是否需要使用专用授权码（App Password）。',
        failure.hint ?? '',
      );
    }
    if (failure.stage == SmtpStage.recipient) {
      return _t('服务器拒绝了该收件人地址。', failure.hint ?? '');
    }
    if (failure.kind == SmtpFailureKind.tls) {
      return _t(
        '无法验证服务器 TLS 证书。如果这是你自己搭建且使用自签名证书的服务器，可在域名高级设置中开启「允许无效或自签名证书」（注意：这会降低传输安全性）。',
        failure.hint ?? '',
      );
    }
    return null;
  }

  String sendOutcomeHeadline(SendOutcome outcome) {
    if (outcome.isPartial) {
      return isZh
          ? '已发送，但有 ${outcome.rejectedRecipients.length} 位收件人被拒收'
          : outcome.headline;
    }
    if (outcome.success) return sentSuccessShort;
    return outcome.failure?.summary ?? _t('发送失败', 'Send failed');
  }

  String? localPartHint(LocalPartResult result) => switch (result.issue) {
    LocalPartIssue.none => null,
    LocalPartIssue.empty => _t('别名不能为空', 'Alias is empty'),
    LocalPartIssue.tooLong => _t(
      '别名长度不能超过 $maxLocalPartLength 个字符',
      'Alias is longer than $maxLocalPartLength characters',
    ),
    LocalPartIssue.leadingDot => _t('不能以点号 (.) 开头', 'Cannot start with a dot'),
    LocalPartIssue.trailingDot => _t('不能以点号 (.) 结尾', 'Cannot end with a dot'),
    LocalPartIssue.consecutiveDots =>
      _t('不能包含连续的点号 (..)', 'Cannot contain two dots in a row'),
    LocalPartIssue.illegalCharacter => _t(
      '字符「${result.offendingCharacter ?? '?'}」在未加引号的别名中不合法',
      '"${result.offendingCharacter ?? '?'}" is not allowed unquoted',
    ),
  };

  String? headerVerdictText(String name, HeaderVerdict verdict) =>
      switch (verdict) {
        HeaderVerdict.allowed => null,
        HeaderVerdict.malformed => _t(
          '邮件头名称格式无效，请仅使用英文字母、数字和连字符。',
          'Not a valid header name. Use letters, digits and hyphens.',
        ),
        HeaderVerdict.reserved => _t(
          '「${name.trim()}」由系统自动生成，不能手动覆盖。',
          '"${name.trim()}" is built by the mailer and cannot be set here.',
        ),
        HeaderVerdict.duplicated => _t(
          '「${name.trim()}」在上方已有专用输入框，重复填写会导致发送两个相同的邮件头。',
          '"${name.trim()}" also has its own field above. Setting both would send the header twice.',
        ),
      };

  String importModeLabel(ImportMode mode) => switch (mode) {
    ImportMode.merge => _t('合并导入', 'Merge'),
    ImportMode.replace => _t('覆盖替换', 'Replace'),
  };

  String importModeDescription(ImportMode mode) => switch (mode) {
    ImportMode.merge => _t(
      '保留现有域名，新增或更新同名的域名配置',
      'Keep existing domains; add or update matching ones',
    ),
    ImportMode.replace => _t(
      '清空当前所有域名并完全替换为备份中的配置',
      'Delete existing domains and replace with the imported set',
    ),
  };

  String formatDelay(Duration delay) {
    if (delay.inMinutes < 1) {
      return isZh ? '${delay.inSeconds} 秒' : '${delay.inSeconds}s';
    }
    if (delay.inHours < 1) {
      return isZh ? '${delay.inMinutes} 分钟' : '${delay.inMinutes}m';
    }
    return isZh ? '${delay.inHours} 小时' : '${delay.inHours}h';
  }

  String formatShortDate(DateTime when) {
    final now = DateTime.now();
    final sameDay =
        when.year == now.year && when.month == now.month && when.day == now.day;
    if (sameDay) {
      return '${when.hour.toString().padLeft(2, '0')}:'
          '${when.minute.toString().padLeft(2, '0')}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (when.year == yesterday.year &&
        when.month == yesterday.month &&
        when.day == yesterday.day) {
      return _t('昨天', 'Yesterday');
    }
    if (isZh) {
      return when.year == now.year
          ? '${when.month}月${when.day}日'
          : '${when.year}/${when.month}/${when.day}';
    }
    return '${when.day}/${when.month}';
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'zh' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
