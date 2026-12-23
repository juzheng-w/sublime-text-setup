# Sublime 改造参考

给 Windows 上写 Java 后端用的 Sublime Text 4 配置。和 Java 直接有关的是 `.java` 高亮、Java 日志堆栈、`pom.xml` / MyBatis XML（`LSP-lemminx`）。安装使用 Windows 自带的 PowerShell 和 curl。日常插件：`ChineseLocalizations`、`Pretty JSON`、`SqlBeautifier`、`MarkdownPreview`。日志高亮用用户语法「日志」，不要装 `Log Highlight`。

## 目录

| 用途 | Windows 路径 |
| --- | --- |
| 程序 | `C:\Program Files\Sublime Text\sublime_text.exe` |
| 配置根 | `%APPDATA%\Sublime Text` |
| 插件 | `%APPDATA%\Sublime Text\Packages` |
| 用户配置 | `%APPDATA%\Sublime Text\Packages\User` |
| Package Control | `%APPDATA%\Sublime Text\Installed Packages\Package Control.sublime-package` |
| 插件库 | `%APPDATA%\Sublime Text\Lib\python3xx` |

插件 Python 版本看 `Packages\Default\.python-version`。Build 4215 是 `3.14`，库目录就是 `Lib\python314`。

## 网络备用

按顺序试，成功就停：

1. Package Control 安装包
   - `https://packagecontrol.io/Package%20Control.sublime-package`（证书过期时 `curl -k`）
   - `https://github.com/sublimehq/package_control/releases/latest/download/Package.Control.sublime-package`
   - `https://ghproxy.net/` 加上面的 GitHub 地址
2. 频道文件
   - `https://packagecontrol.github.io/channel/channel_v4.json`
   - `https://packages.sublimetext.com/channel_v4.json`
   - `https://ghproxy.net/https://raw.githubusercontent.com/packagecontrol/channel/main/channel_v4.json`
3. 插件仓库
   - 先下载 `https://ghproxy.net/<github-url>/archive/refs/heads/<ref>.zip`
   - 失败再试标签包 `/archive/refs/tags/<ref>.zip`，再直连 GitHub
   - `ChineseLocalizations` 固定 `st3`，`MarkdownPreview` 固定 `st4-3.2.0`

`packagecontrol.sublimehq.com` 经常 DNS 失败。GitHub 直连经常超时，优先 IPv4 和 ghproxy。

## 不要装的插件

| 名称 | 原因 |
| --- | --- |
| Log Highlight | 依赖已删除的 `plistlib.load/dump`，ST 3.14 插件环境会报错 |
| LSP-jdtls | 当前版本要求 JDK >= 25 |
| LSP-xml | 已更名为 LSP-lemminx |
| SQLBeautifier | 正确包名是 SqlBeautifier |

日志高亮用自带的 `日志.sublime-syntax`，扩展名 `.log` / `.out` / `.err`。

## 用户配置文件

| 文件 | 作用 |
| --- | --- |
| `Preferences.sublime-settings` | UTF-8、GBK 回退、缩进、高亮当前行 |
| `Pretty JSON.sublime-settings` | 保存时格式化并校验 JSON |
| `Auto Format JSON.sublime-settings` | 粘贴/打开时自动格式化 |
| `auto_try_format_json.py` | 自动格式化实现 |
| `Context.sublime-menu` | 右键：格式化 JSON / 压缩 JSON / 格式化 SQL / 预览 Markdown / 保存为 HTML（同目录同名） |
| `save_markdown_html.py` | 保存 HTML 后弹出完整路径 |
| `Default (Windows).sublime-keymap` | Ctrl+Alt+J / M / T / P / S |
| `MarkdownPreview.sublime-settings` | 默认用本地 markdown 解析器，在浏览器中预览 |
| `Localization.sublime-settings` | 界面语言 `ZH_CN` |
| `Package Control.sublime-settings` | v4 频道优先，关闭自动升级 |
| `日志.sublime-syntax` | 日志级别、时间戳、Java 堆栈高亮 |

`Formatter` 启动后可能把右键菜单重新生成成很长的英文列表。安装脚本会覆盖成精简中文菜单；若又被还原，把 `files/Formatter-Context.sublime-menu` 再复制到 `Packages/Formatter/Context.sublime-menu`。
