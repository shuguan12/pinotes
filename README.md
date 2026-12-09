# PiNotes

**一款为 macOS 打造的原生轻量始终置顶便签应用** —— 100% 纯原生 AppKit 构建，零 SwiftUI 桥接、零第三方依赖，视觉参考 Raycast 与 Linear 的克制极简风格。

![PiNotes 深浅色界面预览](docs/preview.png)

## 为什么做 PiNotes？

在日常工作和学习中，经常需要在**看文档、开视频会议、写代码、看教程或对照其他软件**时随手记下几行想法、待办或临时文案。传统笔记软件过于笨重，系统自带便签又容易被切换窗口盖住或在全屏模式下消失。

PiNotes 专注解决这一个高频刚需：

- **始终停留在视线前方**：支持始终置顶并悬浮在全屏应用上方，无需反复切屏。
- **边看边写不遮挡**：随时拖动滑块调节窗口透明度（`30% ~ 100%`），半透明浮在底层界面上直接打字。
- **即用即走零负担**：常驻菜单栏、不占 Dock，单键显隐；纯本地运行、无账号、无联网、零第三方依赖。

## 核心特性

- **始终置顶 & 全屏悬浮**：基于 `NSPanel` 实现，默认置顶且可在全屏空间上方显示；点击顶栏图钉可随时切换置顶 / 普通窗口。
- **多便签独立窗口**：支持同时打开多张便签，自由拖动与缩放；新建窗口自动级联错开位置。
- **实时透明度调节**：顶栏滑块支持 `30% ~ 100%`（默认 `95%`）平滑调节，兼顾底层可读性与输入清晰度。
- **防误删关闭**：空便签点击关闭直接删除；有内容的便签关闭前弹出确认框，避免误操作丢稿。
- **自动保存与重启恢复**：内容、窗口位置/尺寸、置顶状态与透明度自动保存（输入防抖 + 窗口变动即时保存 + 退出强制落盘），重启后原样恢复。
- **菜单栏常驻**：`LSUIElement = true` 不占 Dock 空间；左键快速显隐所有便签（无便签时自动新建），右键弹出原生简洁菜单。
- **原生编辑体验**：直接使用原生 `NSTextView`（同步聚焦、无桥接层开销），丝滑支持中文输入法（IME）、纯文本粘贴、自动隐藏的 overlay 细滚动条与标准系统快捷键。

## 快速开始

### 环境要求

- macOS 14.0 (Sonoma) 及以上
- Swift 6.0+（Xcode 或 Xcode Command Line Tools）

### 克隆并打包运行

```bash
git clone https://github.com/shuguan12/pinotes.git
cd pinotes

# 编译 Release 版本并打包为独立的 macOS 应用（含 Info.plist 与 ad-hoc 签名）
bash scripts/build_app.sh

# 启动应用
open build/PiNotes.app
```

如需长期使用，可将打包好的应用直接复制到系统应用程序目录：

```bash
cp -R build/PiNotes.app /Applications/
```

开发调试时也可直接运行 `swift build` 进行快速编译检查。

## 使用说明

### 菜单栏与窗口操作

- **菜单栏图标**：
  - **左键点击**：一键显示 / 隐藏所有便签（当前无便签时自动新建一张）。
  - **右键点击**：打开菜单（新建便签、显示全部、隐藏全部、退出 PiNotes）。
- **便签顶栏**：
  - **空白区域**：按住拖动窗口。
  - **左侧按钮**：置顶切换（图钉图标）、新建便签（`+`）。
  - **右侧控件**：透明度滑块（`30% ~ 100%`）、关闭/删除（`×`）。

### 常用快捷键

| 快捷键 | 功能 |
| --- | --- |
| `⌘N` | 新建便签 |
| `⌘W` | 关闭当前便签 |
| `⌘Q` | 退出 PiNotes |
| `⌘Z` / `⇧⌘Z` | 撤销 / 重做 |
| `⌘C` / `⌘V` / `⌘X` / `⌘A` | 复制 / 纯文本粘贴 / 剪切 / 全选 |

## 数据存储与隐私

- **纯本地存储**：所有便签数据仅以明文 JSON 保存在本地路径 `~/Library/Application Support/PiNotes/notes.json`。
- **完全离线**：无云同步、无埋点统计、无任何网络请求，你的文字只留在你自己的 Mac 上。

## 项目结构

```text
pinotes/
├── DESIGN.md                                  # 视觉设计与轻量实现规范
├── Package.swift                              # Swift Package 配置（macOS 14+，零第三方依赖）
├── README.md                                  # 项目说明文档
├── docs/
│   └── preview.png                            # 深浅色界面预览图
├── scripts/
│   └── build_app.sh                           # Release 编译、组装 build/PiNotes.app 与 ad-hoc 签名脚本
└── Sources/PiNotes/
    ├── main.swift                             # 应用入口
    ├── App/
    │   ├── AppDelegate.swift                  # 菜单栏图标、原生菜单、标准 Edit 菜单与生命周期管理
    │   └── NoteWindowController.swift         # 多便签窗口生命周期、级联布局与关闭确认
    ├── Models/
    │   └── NoteItem.swift                     # 便签数据模型（内容、frame、置顶、透明度）
    ├── Storage/
    │   └── NoteStore.swift                    # notes.json 读写、防抖与强制落盘
    ├── Theme/
    │   └── DesignTokens.swift                 # 统一视觉常量（圆角、间距、字号、透明度边界）
    ├── Views/
    │   ├── NoteEditorView.swift               # 纯 AppKit NSTextView 容器（IME 兼容、纯文本粘贴、overlay 滚动条）
    │   └── NoteWindowView.swift               # 纯 AppKit 毛玻璃背景、1px 动态细边框、34pt 可拖拽顶栏与透明度滑块
    └── Windows/
        └── NotePanel.swift                    # NSPanel 配置（置顶层级、全屏浮动、无标题栏拖拽缩放）
```

## 设计规范

详细的视觉规范、参考来源（Raycast / Linear / 原生 macOS 菜单栏工具）与后续迭代约定请参阅 [DESIGN.md](DESIGN.md)。
