#!/usr/bin/env python3
"""检查 Sublime Java 后端环境是否改造完成。"""

from __future__ import annotations

import json
import os
import sys
from pathlib import Path


SKILL_DIR = Path(__file__).resolve().parent.parent
PACKAGES_JSON = SKILL_DIR / "files" / "packages.json"
REQUIRED_USER_FILES = [
    "Preferences.sublime-settings",
    "Default (Windows).sublime-keymap",
    "Context.sublime-menu",
    "Pretty JSON.sublime-settings",
    "Auto Format JSON.sublime-settings",
    "Localization.sublime-settings",
    "Package Control.sublime-settings",
    "auto_try_format_json.py",
    "日志.sublime-syntax",
    "MarkdownPreview.sublime-settings",
    "save_markdown_html.py",
]
REQUIRED_LIBS = [
    "orjson",
    "lsp_utils",
    "sublime_lib",
    "mdpopups",
    "pywinpty",
    "backrefs",
    "markdown",
    "pyyaml",
    "pymdown_extensions",
]


def data_dir() -> Path:
    if os.name == "nt":
        return Path(os.path.expandvars(r"%APPDATA%\Sublime Text"))
    if sys.platform == "darwin":
        return Path.home() / "Library/Application Support/Sublime Text"
    return Path.home() / ".config/sublime-text"


def plugin_python_tag(root: Path) -> str:
    version_file = root / "Packages" / "Default" / ".python-version"
    version = "3.14"
    if version_file.exists():
        text = version_file.read_text(encoding="utf-8").strip()
        if text:
            version = text
    return "python" + version.replace(".", "")


def lib_installed(lib_dir: Path, name: str) -> bool:
    key = name.replace("-", "_").lower()
    if not lib_dir.exists():
        return False
    for child in lib_dir.iterdir():
        n = child.name.lower()
        if n.startswith(key) and n.endswith(".dist-info"):
            return True
        if n == key:
            return True
    return False


def main() -> None:
    root = data_dir()
    errors = []
    packages = json.loads(PACKAGES_JSON.read_text(encoding="utf-8"))["packages"]

    pc = root / "Installed Packages" / "Package Control.sublime-package"
    if not pc.exists() or pc.stat().st_size < 10000:
        errors.append("缺少 Package Control")

    for item in packages:
        dest = root / "Packages" / item["name"]
        if not dest.exists():
            errors.append(f"缺少插件 {item['name']}")

    user_dir = root / "Packages" / "User"
    for name in REQUIRED_USER_FILES:
        if os.name != "nt" and name.endswith(".sublime-keymap"):
            continue
        if not (user_dir / name).exists():
            errors.append(f"缺少用户配置 {name}")

    menu = root / "Packages" / "Default" / "Main.sublime-menu"
    if not menu.exists() or "文件(F)" not in menu.read_text(encoding="utf-8", errors="ignore"):
        errors.append("中文菜单未生效")

    context = user_dir / "Context.sublime-menu"
    if not context.exists():
        errors.append("缺少右键菜单 Context.sublime-menu")

    lib_dir = root / "Lib" / plugin_python_tag(root)
    for name in REQUIRED_LIBS:
        if os.name != "nt" and name == "pywinpty":
            continue
        if not lib_installed(lib_dir, name):
            errors.append(f"缺少依赖库 {name}")

    log_syntax = user_dir / "日志.sublime-syntax"
    if log_syntax.exists() and "text.log" not in log_syntax.read_text(encoding="utf-8", errors="ignore"):
        errors.append("日志高亮语法不完整")

    if errors:
        print("验证失败:")
        for item in errors:
            print(" -", item)
        raise SystemExit(1)

    print("验证通过")
    print(f"配置目录: {root}")
    print(f"依赖库: {lib_dir}")


if __name__ == "__main__":
    main()
