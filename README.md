<div align="center">

![Nightingale Infinite Mail icon](docs/icon-160.png)

# Nightingale Infinite Mail

**Many addresses, one app. / 一个应用，无限发件别名。**

[简体中文文档 (README_ZH.md)](README_ZH.md) · [更新日志 (CHANGELOG.md)](CHANGELOG.md) · [开源协议 (LICENSE)](LICENSE)

</div>

A **send-only**, cross-platform mail client for custom domains you own, where the sender address is genuinely free-form. Configure a domain and its SMTP server once; after that you choose the address every message comes from — the alias before `@` and the display name are both free text, just like a desktop mail client.

```
"Billing" <billing@example.com>
```

> **Open-Source Attribution (GPL-3.0-or-later):**
> Nightingale Infinite Mail is maintained by **[nekomi66](https://github.com/nekomi66)** at
> [nekomi66/nightingale-infinite-mail](https://github.com/nekomi66/nightingale-infinite-mail).
> It is a modified distribution based on [Manymail](https://github.com/bunnypranav/Manymail),
> originally created by **Bunny Pranav** (`Copyright (C) 2026 Bunny Pranav`), and remains
> free software licensed under the **GNU General Public License v3.0 or later**.

## Key Features

- **Unlimited Free-Form Aliases**: Type any local-part before `@yourdomain.com` on every email, or generate a clean random alias with one tap.
- **Reusable Identity Presets**: Save frequently used aliases, display names, Reply-To addresses, and per-identity signatures directly from the composer.
- **Rich Text & Plain Text**: Compose with a clean rich-text editor (with inline `cid:` images and attachments) or switch to pure `text/plain`.
- **Transparent SMTP Diagnostics**: Test connections step-by-step and view redacted raw SMTP transcripts verbatim when a server accepts or rejects a sender.
- **Quick-Fill SMTP Templates**: One-tap setup for Resend, Brevo, SMTP2GO, Mailgun, Postmark, Tencent Exmail, NetEase Enterprise Mail, QQ Mail, and 163 Mail.
- **Bilingual & Themeable**: Full Simplified Chinese (`zh-CN`) and English (`en`) UI with live language switching and Light / Dark / System Material 3 themes.
- **Private & Local-First**: Zero analytics, zero telemetry, zero ads. SMTP passwords live in the platform secure keystore and are redacted from transcripts; encrypted backups use Argon2id + AES-GCM-256.
- **Cross-Platform Builds**: Automated GitHub Actions workflow builds for **Android (APK)**, **Windows**, **macOS**, **Linux**, and **iOS (unsigned)**.

## Building from Source

Requires [Flutter](https://flutter.dev) (3.38+ recommended):

```bash
flutter pub get
flutter test

# Android
flutter build apk --release

# Linux / Windows / macOS
flutter build linux --release
flutter build windows --release
flutter build macos --release
```

## License

Nightingale Infinite Mail is free software distributed under the **GNU General Public License v3.0 or later**.
See [LICENSE](LICENSE) for the full license text and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for bundled package licenses.
