# PiNotes

一款为 macOS 打造的始终置顶轻量便签应用（纯原生 SwiftUI + AppKit，零第三方依赖），视觉参考 Raycast 与 Linear 的克制极简风格。

## 功能特性

- **始终置顶 & 全屏上方浮动**：基于 `NSPanel` 实现，默认置顶并可在全屏应用上方浮动，支持点击顶栏图钉按钮一键切换置顶 / 取消置顶。
- **多便签窗口**：支持同时打开多张独立便签，自由拖动与缩放；新建便签自动级联错开位置。
- **防误删关闭**：空便签点击关闭直接删除，非空便签弹出确认提示防止误删。
- **透明度实时调节**：顶栏内置滑块支持 `30% ~ 100%`（默认 `95%`）实时调节窗口透明度，方便边看底层内容边记录。
- **自动保存与重启恢复**：自动保存每张便签的内容、位置、尺寸、置顶状态和透明度到 `~/Library/Application Support/PiNotes/notes.json`（输入防抖 + 窗口变动保存 + 退出强制落盘），重启后自动恢复。
- **菜单栏常驻**：`LSUIElement = true` 不占 Dock，左键菜单栏图标快速显隐所有便签（无便签时自动新建），右键弹出原生简洁菜单。
- **原生编辑体验**：封装原生 `NSTextView`，流畅支持中文输入法（IME）、纯文本粘贴、overlay 细滚动条与标准系统快捷键。

## 环境要求

- macOS 14.0 (Sonoma) 及以上
- Swift 6.0+（Xcode 或 Xcode Command Line Tools）

## 构建与运行

```bash
# 仅调试编译
swift build

# 编译 Release 版本并打包为独立的 macOS 应用（含 Info.plist 与 ad-hoc 签名）
bash scripts/build_app.sh

# 启动应用
open build/PiNotes.app
```

如需安装到系统应用目录，可直接将 `build/PiNotes.app` 复制到 `/Applications/`。

## 使用说明

- **菜单栏图标**：
  - **左键点击**：切换显示 / 隐藏所有便签（若当前没有便签，则自动新建一张）。
  - **右键点击**：打开菜单（新建便签、显示全部、隐藏全部、退出 PiNotes）。
- **便签顶栏**：
  - 空白区域：按住拖动窗口。
  - 左侧按钮：切换置顶（图钉）、新建便签（`+`）。
  - 右侧控件：透明度滑块（`30% ~ 100%`）、关闭/删除（`×`）。
- **常用快捷键**：
  - `⌘N`：新建便签
  - `⌘W`：关闭当前便签
  - `⌘Q`：退出 PiNotes
  - `⌘C` / `⌘V` / `⌘X` / `⌘A` / `⌘Z` / `⇧⌘Z`：标准文本编辑与撤销/重做

## 项目结构

```text
pinotes/
├── DESIGN.md                                  # 视觉设计与轻量实现规范
├── Package.swift                              # Swift Package 配置（macOS 14+，无第三方依赖）
├── README.md                                  # 项目说明文档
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
    │   ├── NoteEditorView.swift               # NSTextView 封装（IME 兼容、纯文本粘贴、overlay 滚动条）
    │   └── NoteWindowView.swift               # 毛玻璃背景、1px 细边框与 34pt 极简顶栏
    └── Windows/
        └── NotePanel.swift                    # NSPanel 配置（置顶层级、全屏浮动、无标题栏拖拽缩放）
```

## 设计规范

详细的视觉规范、参考来源与后续迭代约定请参阅 [DESIGN.md](DESIGN.md)。
