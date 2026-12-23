# Sublime Java 后端环境

一套给 Windows 用的 Sublime Text 4 配置。装好后可以直接当 Java 后端编辑器使用：中文界面、JSON/SQL 格式化、日志高亮、Markdown 预览。

别人拿到仓库后，不用看脚本细节，按下面做即可。

## 先安装这些

只需要先装 [Sublime Text 4](https://www.sublimetext.com/)。

不需要安装 Python，也不需要安装 Git。安装脚本使用 Windows 自带的 PowerShell 和 curl。

## 安装

1. 打开仓库页面，点 **Code -> Download ZIP**，解压
2. 双击 `安装.bat`
3. 看到「验证通过」就完成

如果电脑已经有 Git，也可以：

```bash
git clone https://github.com/juzheng-w/sublime-java-setup.git
cd sublime-java-setup
```

然后再双击 `安装.bat`。

## 装好后能用什么

- 中文菜单
- 右键格式化 JSON、压缩 JSON、格式化 SQL
- 打开 `.log`、`.java`、`.sql` 会高亮
- 打开 `.md` 后可预览，或保存为同目录同名 HTML

| 快捷键 | 作用 |
| --- | --- |
| `Ctrl+Alt+J` | 格式化 JSON |
| `Ctrl+Alt+M` | 压缩 JSON |
| `Ctrl+Alt+T` | 打开终端 |
| `Ctrl+Alt+P` | 预览 Markdown |
| `Ctrl+Alt+S` | 保存为 HTML |

保存 HTML 后会弹出完整路径。例如 `规范.md` 会在同目录生成 `规范.html`。

## 升级不会覆盖个人配置

- Sublime 升级后，个人配置仍在 `%APPDATA%\Sublime Text\Packages\User`
- 再次运行安装时，已有用户配置会保留，只补缺失项
- 只有要恢复标准配置时，才执行：

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1 -Force
```

字号、主题可以自己改。

## 说明

- 当前面向 Windows 10 / 11
- 本机 JDK 低于 25 时，不会安装 Java 语言服务
- 更细的维护说明见 [使用说明.md](使用说明.md)、[规范.md](规范.md)
