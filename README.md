# DeepSeek GUI (macOS 封装)

把本机 DeepSeek Harness Web GUI（`http://127.0.0.1:3080`）封装成原生 macOS 桌面应用。

- 技术：Swift + WKWebView（WebKit），无 Electron / 无 API Key，体积约几十 KB。
- 架构：arm64（Apple Silicon），系统要求 macOS 12.0+。
- 图标：`@lobehub/icons` 的 DeepSeek 鲸鱼（`deepseek-color.svg`），蓝色鲸鱼 + 白底。

## 使用

1. 先确保 Harness Web GUI 已在 `http://127.0.0.1:3080` 运行。
2. 双击 `/Applications/DeepSeek.app`（本机为 `~/Applications/DeepSeek.app`）。
3. 若服务未启动会显示友好错误页，启动后按 `⌘R` 重新加载。

## 重新构建

```bash
./build.sh
```

产物在 `build/DeepSeek.app`，安装：

```bash
cp -R build/DeepSeek.app ~/Applications/
```

## 文件

- `src/main.swift` —— 应用入口（窗口 + WKWebView + 加载失败兜底页）
- `Info.plist` —— 应用元信息（含 `NSAllowsLocalNetworking` 允许本地 http、`CFBundleIconFile` 指向图标）
- `assets/deepseek-color.svg` —— `@lobehub/icons` 的 DeepSeek 彩色鲸鱼矢量源
- `make_icon.swift` —— 用系统 NSImage/CoreSVG 渲染 SVG，叠加到白色 squircle，输出 1024×1024 PNG
- `make_icns.sh` —— 把 PNG 转成 macOS `.icns`
- `build.sh` —— 一键编译 + 生成图标 + ad-hoc 签名

## 换图标

- 换颜色：编辑 `assets/deepseek-color.svg` 里的 `fill` 属性（或用 `deepseek.svg` 单色版），再 `./build.sh`。
- 换大小/位置：编辑 `make_icon.swift` 里的 `TARGET_WHALE_WIDTH` 与 squircle 背景色。
