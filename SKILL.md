---
name: sublime-java-setup
description: >-
  把 Windows 上的 Sublime Text 4 配成 Java 后端日常编辑环境：Java 高亮、Java 日志堆栈、
  pom.xml / MyBatis XML 提示；另有中文界面（ChineseLocalizations）、JSON/SQL 格式化
  （Pretty JSON、SqlBeautifier）、Markdown 预览（MarkdownPreview）。
  适用于用户说换电脑、重装 Sublime、安装 Sublime 插件、JSON 格式化、中文界面、
  日志高亮、预览 Markdown、按 sublime-java-setup 改造时。
  安装只需先装好 Sublime Text 4。这不是 Java IDE。
---

# Sublime Text 4（Java 后端日常用）

换电脑或重装后，按本 skill 把 Sublime Text 4 恢复成同一套配置。优先执行脚本，不要凭记忆手装。

公开仓库是 `https://github.com/juzheng-w/sublime-java-setup`。给别人用时，让对方看 [README.md](README.md) 并双击 `安装.bat`。不要让对方分别阅读规范、参考和脚本。

## 先看这个

1. 本机先装好 **Sublime Text 4**。脚本不负责下载安装包。
2. 进入本 skill 目录，执行：

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/install.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1
```

安装使用 Windows 自带的 PowerShell 和 curl。

3. 验证通过后再告诉用户：中文菜单、JSON 右键格式化、`.log` / `.sql` / `.java` 高亮是否可用。

配置快照在 [files/User](files/User)。插件清单在 [files/packages.json](files/packages.json)。网络失败时的备用地址见 [reference.md](reference.md)。给人看的完整标准见 [规范.md](规范.md)。

## 改造结果

- 界面中文：`ChineseLocalizations` + `Localization.sublime-settings` 的 `ZH_CN`
- JSON：`Pretty JSON`，保存时美化、粘贴/打开压缩 JSON 自动格式化、右键「格式化 JSON / 压缩 JSON」
- SQL：`SqlBeautifier`，右键「格式化 SQL」
- 高亮：自带 Java / SQL / XML / YAML；Dockerfile 用 `Dockerfile Syntax Highlighting`；日志用 `files/User/日志.sublime-syntax`，不要装 `Log Highlight`
- Markdown：`MarkdownPreview`，右键「预览 Markdown」或 `Ctrl+Alt+P` 用浏览器预览；右键「保存为 HTML（同目录同名）」或 `Ctrl+Alt+S` 存盘，保存后弹出完整路径
- 中文输入：`IMESupport`；打开 GBK：`ConvertToUTF8`
- 快捷键：`Ctrl+Alt+J` 格式化 JSON，`Ctrl+Alt+M` 压缩 JSON，`Ctrl+Alt+T` 打开终端，`Ctrl+Alt+P` 预览 Markdown，`Ctrl+Alt+S` 保存为 HTML

## 执行规则

- 只改 Sublime 配置目录和插件，不改业务项目代码
- 已存在的插件目录和用户配置默认跳过，升级或重跑都不得覆盖个人改动
- 只有用户明确要求恢复标准配置时，才加 `-Force`
- 不要安装 `Log Highlight`：当前 Sublime 插件 Python 已去掉 `plistlib.load/dump`
- 不要安装 `LSP-jdtls`，除非本机 JDK **>= 25**。JDK 8 / 17 / 21 都不够
- 插件名用当前真实名称：`LSP-lemminx`（不是 `LSP-xml`），`SqlBeautifier`（不是 `SQLBeautifier`）
- Markdown 预览安装 `MarkdownPreview`，并固定 `st4-3.2.0`。不要装旧的 revolunet `Markdown Preview`
- 国内网络按 [reference.md](reference.md) 的备用地址重试，不要卡在 GitHub 直连
- 安装结束后必须跑 `scripts/verify.ps1`，失败就修到通过

## 换电脑怎么带

把整个 `sublime-java-setup` 目录拷到新电脑的个人技能目录，例如：

- `~/.cursor/skills/sublime-java-setup`
- `~/.claude/skills/sublime-java-setup`
- `~/.agents/skills/sublime-java-setup`

同一台 Windows 只想最快搬家时，也可以直接复制 `%APPDATA%\Sublime Text` 下的 `Packages`、`Installed Packages`、`Lib`。跨版本或插件 Python 变了，仍以本 skill 重装为准。

## 验收

`verify.ps1` 至少检查：

- Package Control 已安装
- 清单里的插件目录都在
- `Packages/User` 下的配置、自动格式化脚本、日志语法都在
- 主菜单出现「文件(F)」
- `Lib/python3xx` 里有 LSP / Terminus 需要的库
