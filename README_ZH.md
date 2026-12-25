<div align="center">

![Nightingale Infinite Mail 图标](docs/icon-160.png)

# Nightingale Infinite Mail

**一个应用，无限发件别名。**

[English README](README.md) · [更新日志 (CHANGELOG.md)](CHANGELOG.md) · [开源协议 (LICENSE)](LICENSE)

</div>

**Nightingale Infinite Mail** 是一款专注于**发件**的开源跨平台邮件客户端，专为拥有自有域名及泛解析/自定义发件规则的用户打造。

只需配置一次你的域名与 SMTP 发件服务器，之后每次写邮件时都可以自由填写 `@` 之前的任意发件别名与显示名称，彻底摆脱传统手机邮箱 App 将发件地址锁死为登录账号的限制。

```
"账单通知" <billing@yourdomain.com>
```

## 核心特性与优化

- **完整简体中文 & 双语切换**：全应用所有界面、弹窗、验证提示、SMTP 阶段/错误原因说明、富文本工具栏均完整中文化，支持在「设置 → 外观与语言」中随时切换 `简体中文 / English / 跟随系统`。
- **现代 Material 3 卡片设计 & 深浅色主题**：支持「跟随系统 / 浅色模式 / 深色模式」自由切换，统一卡片分区与柔和交互动效，并将底部导航精简为更舒适的 5 个标签页（写邮件 / 草稿与待发 / 已发送 / 域名 / 设置）。
- **无限别名发件效率工具**：
  - **一键随机别名**：别名输入框内置随机生成按钮，一键生成 8 位干净无歧义随机别名。
  - **一键存为常用身份**：写信时填好别名和显示名称后，可直接保存为该域名的常用身份预设。
  - **一键复制发件地址**：点击实时预览条即可复制完整的发件邮箱地址。
- **省心的域名与 SMTP 配置**：
  - 内置常见发件服务商快捷模板（Resend、Brevo、SMTP2GO、Mailgun、Postmark、腾讯企业邮、网易企业邮、QQ 邮箱、163 邮箱）。
  - SMTP 密码/授权码输入框支持显示与隐藏切换。
  - 实时连接测试与完整脱敏 SMTP 通信日志，服务器拒信原因一目了然。
- **隐私与安全**：零统计、零遥测、零广告；SMTP 密码仅保存在系统安全密钥库中，支持基于 Argon2id + AES-GCM-256 的加密配置备份与迁移。
- **全平台自动编译**：通过 GitHub Actions 自动构建 Android、Windows、macOS、Linux 与 iOS（未签名）版本。

## 本地构建

需要 Flutter SDK（推荐 3.38+）：

```bash
flutter pub get
flutter test

# Android
flutter build apk --release

# 桌面端
flutter build windows --release
flutter build macos --release
flutter build linux --release
```

## 开源协议与致谢

本项目由 **[nekomi66](https://github.com/nekomi66)** 在 [nekomi66/nightingale-infinite-mail](https://github.com/nekomi66/nightingale-infinite-mail) 维护。

本项目基于 **Bunny Pranav** 原创的开源项目 [Manymail](https://github.com/bunnypranav/Manymail)（`Copyright (C) 2026 Bunny Pranav`）修改与衍生，继续严格遵循 **GNU General Public License v3.0 or later (GPL-3.0-or-later)** 协议开源。完整协议全文见 [LICENSE](LICENSE)。
