# POLYPULSE · 节奏几何

一个轻量、可交互的多边形节奏可视化鼓机与合成器：圆盘上的同心环代表不同鼓声部与旋律轨，开启的鼓点连成几何多边形，扫描指针旋转触发节拍。

## Android 安装包下载

前往 [Releases 页面](https://github.com/wyxwyxwyxwyx666/Polypulse/releases/latest) 直接下载最新版 **`POLYPULSE.apk`**（支持 Android 7.0+，离线运行，支持 WAV 音频导出至系统「下载」目录、本地音效上传与背景图片裁剪）。

## 主要特性

- **多风格预设**：内置 House、Reggaeton、Boom Bap、Trap、UK Garage、Drum and Bass、Amen Break 与自定义空预设。
- **实时编辑**：点击圆周节点开关鼓点，点击圆环打开声部面板调整音色、合成器参数、音量、颜色、步数、欧几里得鼓点数与旋转偏移；双指缩放圆盘。
- **主题与背景**：内置纯白、陶瓷灰、演播室深色三套主题，支持自定义背景色或裁剪本地图片作为背景。
- **音频导出**：内置 `OfflineAudioContext` 离线渲染导出 `.wav` 循环音频。

## 仓库结构

- `index.html`：单文件 Web 应用（可直接在浏览器打开或部署至 GitHub Pages）。
- `android/`：零第三方依赖的原生 Android WebView 打包工程（原生 `MediaStore` 导出、系统文件选择器与状态栏主题联动）。

## 本地重新打包 APK（Windows PowerShell）

需本机已安装 JDK 与 Android SDK（`platforms/android-34` 及 `build-tools/36.1.0`）：

```powershell
# 设置签名密钥密码（首次运行会自动在本地生成签名证书，不提交至 Git）
$env:KEYSTORE_PASS = "your-secret-password"
./android/build.ps1
```
