# 灯塔 · 安卓测试版

给朋友测手感的手机版测试包，与 iPhone 版同一套界面（会话列表 / 工作室群 / 成员私聊）。

- **纯本地演示**：不连任何后端、不带账号与令牌，`AndroidManifest` 里刻意不申请 `INTERNET` 权限；成员回复为本地模拟，界面已标注「测试版」。
- **技术路线**：WebView 套壳——单个 Java Activity 加载包内 `assets/index.html`（与设计图同源的 HTML/CSS/JS），三屏、发送、模拟回复逐字出现、@ 点名、开会/派活快捷键都在本地跑。
- **构建**：GitHub Actions（`.github/workflows/build-apk.yml`）出 debug 签名 APK，可直接安装；同时发布到 Release `v0.1-test` 供直接下载，并跑模拟器截图 job（失败不挡 APK）。

## 安装（朋友第一步）

点 Release 里的 `lighthouse-android-test.apk` 下载，点开安装；如提示「未知来源」，按提示允许本次安装即可。装好桌面上叫「灯塔测试版」。
