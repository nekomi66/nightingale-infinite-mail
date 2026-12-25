# Changelog

All notable changes to **Nightingale Infinite Mail** are documented in this file.

Nightingale Infinite Mail is a modified distribution of [Manymail](https://github.com/bunnypranav/Manymail)
(originally created by Bunny Pranav under GPL-3.0-or-later), maintained by [nekomi66](https://github.com/nekomi66).

## [1.0.0] - 2026-12-24

### Added
- **Full Simplified Chinese localization & language switcher**: Complete Simplified Chinese (`zh-CN`) and English (`en`) UI translations across every screen, dialog, validation hint, SMTP connection test step, and rich-text toolbar, switchable live in Settings (`简体中文 / English / System`).
- **Light / Dark / System theme switcher**: Instant Material 3 theme mode selection in Settings.
- **One-tap random alias generator**: Built-in dice button in the composer's alias field to generate clean 8-character random aliases on the fly.
- **One-tap save current identity as preset**: Save the currently typed alias and display name directly as a reusable identity chip without leaving the composer.
- **One-tap copy From address**: Tap the live `From` preview banner to copy the assembled sender address to the clipboard.
- **Common SMTP provider presets**: Quick-fill templates in the domain editor for Resend, Brevo, SMTP2GO, Mailgun, Postmark, Tencent Exmail, NetEase QiYe, QQ Mail, and 163 Mail.
- **Password visibility toggle**: Show/hide toggle for SMTP passwords and authorization codes in the domain editor.
- **Cross-platform builds & GitHub Actions CI**: Added Linux, Windows, macOS, and iOS platform scaffolding with safe desktop guards for mobile-only plugins (`workmanager`, `receive_sharing_intent`), plus an automated GitHub Actions workflow compiling Android, Linux, Windows, macOS, and unsigned iOS artifacts.
- **New minimalist line-art app icon**: Replaced launcher and desktop icons across Android (legacy + adaptive foreground), iOS, macOS, Windows, and documentation.

### Changed
- **Rebranded as Nightingale Infinite Mail** (`nekomi66/nightingale-infinite-mail`) with GPL-3.0-or-later compliant attribution to upstream author Bunny Pranav.
- **Streamlined 5-tab Material 3 navigation**: Merged Drafts and Outbox into a unified Queue tab with an in-page segmented switcher and attention badges, giving comfortable spacing on narrow screens.
- **Polished Material 3 card-based UI**: Redesigned composer, domains, identities, drafts, outbox, sent log, and settings with grouped cards, soft filled inputs, floating snackbars, and refined empty states.
- **Direct Identities shortcut**: Exposed identity preset management directly on each domain card.

### Fixed
- Applying an identity preset with a custom signature now inserts the signature when the message body is empty.
