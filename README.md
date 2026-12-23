# Sublime Java 后端环境

面向 Windows 的 Sublime Text 4 Java 后端环境：中文界面、JSON/SQL 格式化、日志高亮、Markdown 预览。

本机只需先装 Sublime Text 4。安装使用 Windows 自带的 PowerShell 和 curl，不需要另装 Python 或 Git。

别人拿到仓库后，不用看脚本细节，按下面做即可。

## 这次优化了什么

相对刚装好的 Sublime Text，这套环境主要补了这些能力：

| 优化点 | 装好后的效果 |
| --- | --- |
| 安装更简单 | 只需要先装 Sublime Text 4。下载 ZIP 后双击 `安装.bat` 即可，不用另装 Python，也不用另装 Git |
| 中文界面 | 菜单变成中文，例如「文件(F)」 |
| JSON 更好用 | 保存时自动美化；粘贴或打开压缩 JSON 会自动展开；右键可格式化或压缩 |
| SQL 格式化 | 右键「格式化 SQL」 |
| 日志高亮 | 打开 `.log` 后，ERROR、WARN、INFO、时间戳、Java 堆栈颜色不同 |
| 代码高亮 | Java、SQL、XML、YAML、Dockerfile 可直接识别 |
| Markdown | 可在浏览器预览；也可保存为同目录同名 HTML，保存后弹出完整路径 |
| 中文输入 | 候选框跟随光标，打开 GBK 文件不容易乱码 |
| 升级安全 | Sublime 升级、再次安装，都不会覆盖你改过的字号、主题等个人配置 |
| 国内网络 | 插件优先走备用下载地址，减少 GitHub 直连失败 |

本机 JDK 低于 25 时，不会安装 Java 语言服务。这不影响上面这些日常编辑能力。

## 先安装这些

只需要先装 [Sublime Text 4](https://www.sublimetext.com/)。

安装脚本使用 Windows 自带的 PowerShell 和 curl。

## 安装

1. 打开仓库页面，点 **Code -> Download ZIP**，解压
2. 双击 `安装.bat`
3. 看到「验证通过」就完成

安装过程中会关闭并重新打开 Sublime。

如果电脑已经有 Git，也可以：

```bash
git clone https://github.com/juzheng-w/sublime-java-setup.git
cd sublime-java-setup
```

然后再双击 `安装.bat`。

## 装好后怎么用

- 中文菜单
- 右键：格式化 JSON、压缩 JSON、格式化 SQL、预览 Markdown、保存为 HTML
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
- 安装不需要本机 Python。仓库里如果看到 `.py`，那是 Sublime 插件脚本，由编辑器自己运行
- 安装失败时，把 `安装.bat` 窗口里的报错发给维护人
- 更细的维护说明见 [使用说明.md](使用说明.md)、[规范.md](规范.md)
