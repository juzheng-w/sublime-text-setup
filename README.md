# Sublime Java 后端环境

一套给 Windows 用的 Sublime Text 4 配置。装好后可以直接当 Java 后端编辑器使用：中文界面、JSON/SQL 格式化、日志高亮、Markdown 预览。

别人拿到仓库后，不用看脚本细节，按下面做即可。

## 先安装这些

1. [Sublime Text 4](https://www.sublimetext.com/)
2. [Python 3.9+](https://www.python.org/downloads/)，安装时勾选加入 PATH
3. [Git](https://git-scm.com/download/win)

Windows 一般自带 curl。

## 安装

```bash
git clone https://github.com/juzheng-w/sublime-java-setup.git
cd sublime-java-setup
```

然后双击 `安装.bat`。看到「验证通过」就完成。

也可以手动执行：

```bash
python scripts/install.py
python scripts/verify.py
```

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
- 只有要恢复标准配置时，才执行 `python scripts/install.py --force`

字号、主题可以自己改。

## 说明

- 当前面向 Windows 10 / 11
- 本机 JDK 低于 25 时，不会安装 Java 语言服务
- 更细的维护说明见 [使用说明.md](使用说明.md)、[规范.md](规范.md)
