#!/usr/bin/env python3
"""按 skill 快照安装 Sublime Text 4 的 Java 后端环境。"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
import zipfile
from pathlib import Path


SKILL_DIR = Path(__file__).resolve().parent.parent
FILES_DIR = SKILL_DIR / "files"
USER_SRC = FILES_DIR / "User"
PACKAGES_JSON = FILES_DIR / "packages.json"
PROXY_PREFIX = "https://ghproxy.net/"

PACKAGE_CONTROL_URLS = [
    "https://packagecontrol.io/Package%20Control.sublime-package",
    "https://github.com/sublimehq/package_control/releases/latest/download/Package.Control.sublime-package",
    "https://ghproxy.net/https://github.com/sublimehq/package_control/releases/latest/download/Package.Control.sublime-package",
]
CHANNEL_URLS = [
    "https://packagecontrol.github.io/channel/channel_v4.json",
    "https://packages.sublimetext.com/channel_v4.json",
    "https://ghproxy.net/https://raw.githubusercontent.com/packagecontrol/channel/main/channel_v4.json",
]


def log(message: str) -> None:
    print(message, flush=True)


def fail(message: str) -> None:
    raise SystemExit(message)


def run(cmd, timeout=120, check=False):
    return subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        timeout=timeout,
        check=check,
        encoding="utf-8",
        errors="replace",
    )


def which_curl() -> str:
    curl = shutil.which("curl") or shutil.which("curl.exe")
    if not curl:
        fail("找不到 curl，无法下载 Package Control 和依赖库")
    return curl


def download(url: str, dest: Path, insecure: bool = False, timeout: int = 60) -> bool:
    dest.parent.mkdir(parents=True, exist_ok=True)
    curl = which_curl()
    cmd = [
        curl,
        "-4",
        "-L",
        "--fail",
        "--connect-timeout",
        "15",
        "--max-time",
        str(timeout),
        "-o",
        str(dest),
        url,
    ]
    if insecure:
        cmd.insert(1, "-k")
    result = run(cmd, timeout=timeout + 10)
    ok = result.returncode == 0 and dest.exists() and dest.stat().st_size > 100
    if ok:
        log(f"下载成功 {dest.name} ({dest.stat().st_size} bytes)")
        return True
    if dest.exists():
        dest.unlink()
    err = (result.stderr or result.stdout or "").strip().splitlines()
    log(f"下载失败 {url} :: {err[-1] if err else result.returncode}")
    return False


def download_first(urls, dest: Path, timeout: int = 60) -> bool:
    for url in urls:
        insecure = "packagecontrol.io" in url
        if download(url, dest, insecure=insecure, timeout=timeout):
            return True
    return False


def sublime_paths():
    if os.name == "nt":
        data = Path(os.path.expandvars(r"%APPDATA%\Sublime Text"))
        exe_candidates = [
            Path(r"C:\Program Files\Sublime Text\sublime_text.exe"),
            Path(os.path.expandvars(r"%LOCALAPPDATA%\Programs\Sublime Text\sublime_text.exe")),
        ]
    elif sys.platform == "darwin":
        data = Path.home() / "Library/Application Support/Sublime Text"
        exe_candidates = [Path("/Applications/Sublime Text.app/Contents/SharedSupport/bin/subl")]
    else:
        data = Path.home() / ".config/sublime-text"
        exe_candidates = [Path("/opt/sublime_text/sublime_text"), Path("/usr/bin/subl")]

    exe = next((p for p in exe_candidates if p.exists()), None)
    if exe is None:
        found = shutil.which("sublime_text") or shutil.which("subl")
        exe = Path(found) if found else None
    if exe is None or not exe.exists():
        fail("未找到 Sublime Text，请先安装 Sublime Text 4")
    return exe, data


def plugin_python_tag(data_dir: Path) -> str:
    version_file = data_dir / "Packages" / "Default" / ".python-version"
    version = "3.14"
    if version_file.exists():
        text = version_file.read_text(encoding="utf-8").strip()
        if text:
            version = text
    return "python" + version.replace(".", "")


def stop_sublime() -> None:
    if os.name == "nt":
        run(["taskkill", "/IM", "sublime_text.exe", "/F"], timeout=20)
    else:
        run(["pkill", "-f", "sublime_text"], timeout=20)
    time.sleep(1)


def start_sublime(exe: Path) -> None:
    if os.name == "nt":
        subprocess.Popen([str(exe)], close_fds=True)
    else:
        subprocess.Popen([str(exe)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def load_manifest() -> dict:
    return json.loads(PACKAGES_JSON.read_text(encoding="utf-8"))


def install_package_control(data_dir: Path) -> None:
    dest_dir = data_dir / "Installed Packages"
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / "Package Control.sublime-package"
    if dest.exists() and dest.stat().st_size > 10000:
        log("Package Control 已存在，跳过下载")
        return
    tmp = Path(os.environ.get("TEMP") or "/tmp") / "Package Control.sublime-package"
    if not download_first(PACKAGE_CONTROL_URLS, tmp, timeout=90):
        fail("Package Control 下载失败，请检查网络后重试")
    shutil.copy2(tmp, dest)
    log(f"已安装 Package Control -> {dest}")


def clone_repo(url: str, dest: Path, branch: str | None = None) -> bool:
    if dest.exists():
        shutil.rmtree(dest)
    cmd = ["git", "clone", "--depth", "1"]
    if branch:
        cmd.extend(["-b", branch])
    proxy_url = PROXY_PREFIX + url
    for candidate in (proxy_url, url):
        log(f"克隆 {dest.name} <- {candidate}")
        result = run(cmd + [candidate, str(dest)], timeout=180)
        if result.returncode == 0 and dest.exists():
            git_dir = dest / ".git"
            if git_dir.exists():
                shutil.rmtree(git_dir, ignore_errors=True)
            return True
        if dest.exists():
            shutil.rmtree(dest, ignore_errors=True)
        err = (result.stderr or "").strip().splitlines()
        log(f"克隆失败 {candidate} :: {err[-1] if err else result.returncode}")
    return False


def install_packages(data_dir: Path, force: bool) -> None:
    packages_dir = data_dir / "Packages"
    packages_dir.mkdir(parents=True, exist_ok=True)
    failed = []
    for item in load_manifest()["packages"]:
        dest = packages_dir / item["name"]
        if dest.exists() and not force:
            log(f"插件已存在，跳过 {item['name']}")
            continue
        if not clone_repo(item["url"], dest, item.get("branch")):
            failed.append(item["name"])
    if failed:
        fail("插件安装失败: " + ", ".join(failed))


def copy_user_files(data_dir: Path, force: bool) -> None:
    user_dir = data_dir / "Packages" / "User"
    user_dir.mkdir(parents=True, exist_ok=True)
    for src in USER_SRC.iterdir():
        if not src.is_file():
            continue
        dest = user_dir / src.name
        # 升级或重跑安装时保留个人改过的配置，避免被标准快照盖掉
        if dest.exists() and not force:
            log(f"保留已有用户配置 {src.name}")
            continue
        shutil.copy2(src, dest)
        log(f"写入用户配置 {src.name}")


def copy_formatter_menu(data_dir: Path) -> None:
    src = FILES_DIR / "Formatter-Context.sublime-menu"
    dest = data_dir / "Packages" / "Formatter" / "Context.sublime-menu"
    if src.exists() and dest.parent.exists():
        shutil.copy2(src, dest)
        log("已写入精简中文 Formatter 右键菜单")


def java_major() -> int | None:
    result = run(["java", "-version"], timeout=15)
    text = (result.stderr or "") + (result.stdout or "")
    match = re.search(r'version "(\d+)(?:\.(\d+))?', text)
    if not match:
        return None
    major = int(match.group(1))
    if major == 1 and match.group(2):
        return int(match.group(2))
    return major


def maybe_install_jdtls(data_dir: Path, force: bool) -> None:
    major = java_major()
    dest = data_dir / "Packages" / "LSP-jdtls"
    if major is None or major < 25:
        log(f"跳过 LSP-jdtls，当前 JDK={major}，需要 >= 25")
        return
    if dest.exists() and not force:
        log("LSP-jdtls 已存在，跳过")
        return
    if not clone_repo("https://github.com/sublimelsp/LSP-jdtls.git", dest):
        log("LSP-jdtls 安装失败，其它功能不受影响")


def pick_release(item: dict, py_version: str):
    chosen = None
    for rel in item.get("releases") or []:
        pyvers = rel.get("python_versions") or []
        plats = rel.get("platforms") or ["*"]
        if py_version not in pyvers and "*" not in pyvers:
            continue
        if os.name == "nt":
            ok_plat = any(p in ("*", "windows-x64", "windows") for p in plats)
        elif sys.platform == "darwin":
            ok_plat = any(p in ("*", "osx-x64", "osx-arm64", "osx") for p in plats)
        else:
            ok_plat = any(p in ("*", "linux-x64", "linux") for p in plats)
        if not ok_plat:
            continue
        url = (rel.get("url") or "").lower()
        # 跳过自由线程 wheel，例如 cp314t，避免和 Sublime 自带解释器不匹配
        if "cp314t" in url or "cp313t" in url:
            continue
        chosen = rel
        break
    return chosen


def already_installed(target: Path, name: str) -> bool:
    key = name.replace("-", "_").lower()
    if not target.exists():
        return False
    for child in target.iterdir():
        n = child.name.lower()
        if n.startswith(key) and n.endswith(".dist-info"):
            return True
        if n == key or n == name.lower():
            return True
    return False


def normalize_req(req: str) -> str:
    return re.split(r"[<>=!~;\[]", req, maxsplit=1)[0].strip()


def install_libraries(data_dir: Path) -> None:
    py_tag = plugin_python_tag(data_dir)
    py_version = py_tag.replace("python", "")
    if len(py_version) >= 2:
        py_version = py_version[0] + "." + py_version[1:]
    target = data_dir / "Lib" / py_tag
    target.mkdir(parents=True, exist_ok=True)

    channel_path = Path(os.environ.get("TEMP") or "/tmp") / "channel_v4.json"
    if not download_first(CHANNEL_URLS, channel_path, timeout=90):
        fail("channel_v4.json 下载失败，无法安装插件库")

    channel = json.loads(channel_path.read_text(encoding="utf-8"))
    libs = {}
    for items in channel.get("libraries_cache", {}).values():
        for item in items:
            libs[item["name"].lower()] = item

    cache = Path(os.environ.get("TEMP") or "/tmp") / "sublime-wheels"
    cache.mkdir(parents=True, exist_ok=True)
    queue = list(load_manifest()["libraries"])
    seen = set()
    failed = []

    while queue:
        name = queue.pop(0)
        key = name.lower()
        if key in seen:
            continue
        seen.add(key)
        item = libs.get(key) or libs.get(key.replace("_", "-"))
        if not item:
            log(f"频道中没有库 {name}")
            failed.append(name)
            continue
        if already_installed(target, item["name"]):
            log(f"库已存在，跳过 {item['name']}")
        else:
            rel = pick_release(item, py_version)
            if not rel or not rel.get("url"):
                log(f"没有匹配的库版本 {item['name']} python={py_version}")
                failed.append(item["name"])
                continue
            url = rel["url"]
            filename = url.rstrip("/").split("/")[-1]
            dest = cache / filename
            urls = [url]
            if "github.com" in url or "githubusercontent.com" in url:
                urls.append(PROXY_PREFIX + url)
            if not dest.exists() or dest.stat().st_size < 100:
                if not download_first(urls, dest, timeout=90):
                    failed.append(item["name"])
                    continue
            log(f"解压库 {dest.name}")
            with zipfile.ZipFile(dest) as zf:
                zf.extractall(target)

        for info in target.glob("*.dist-info"):
            meta = info / "METADATA"
            if not meta.exists():
                continue
            text = meta.read_text(encoding="utf-8", errors="ignore")
            pkg_name = None
            reqs = []
            for line in text.splitlines():
                if line.startswith("Name:"):
                    pkg_name = line.split(":", 1)[1].strip()
                elif line.startswith("Requires-Dist:"):
                    reqs.append(line.split(":", 1)[1].strip())
            if not pkg_name or pkg_name.lower() != item["name"].lower():
                continue
            for req in reqs:
                if "extra ==" in req:
                    continue
                dep = normalize_req(req)
                if dep and dep.lower() not in seen:
                    queue.append(dep)

    if failed:
        fail("依赖库安装失败: " + ", ".join(failed))
    log(f"依赖库已就绪 -> {target}")


def wait_for_chinese_menu(data_dir: Path, timeout: int = 40) -> None:
    menu = data_dir / "Packages" / "Default" / "Main.sublime-menu"
    deadline = time.time() + timeout
    while time.time() < deadline:
        if menu.exists() and "文件(F)" in menu.read_text(encoding="utf-8", errors="ignore"):
            log("中文菜单已生效")
            return
        time.sleep(2)
    log("等待中文菜单超时，稍后可再运行 verify.py")


def parse_args():
    parser = argparse.ArgumentParser(description="安装 Sublime Java 后端环境")
    parser.add_argument("--force", action="store_true", help="已存在的插件和用户配置也重新覆盖")
    parser.add_argument("--no-restart", action="store_true", help="安装后不自动启动 Sublime")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    if not USER_SRC.exists():
        fail(f"缺少配置快照: {USER_SRC}")
    exe, data_dir = sublime_paths()
    log(f"Sublime 程序: {exe}")
    log(f"配置目录: {data_dir}")

    stop_sublime()
    data_dir.mkdir(parents=True, exist_ok=True)
    install_package_control(data_dir)
    install_packages(data_dir, force=args.force)
    maybe_install_jdtls(data_dir, force=args.force)
    copy_user_files(data_dir, force=args.force)
    copy_formatter_menu(data_dir)
    install_libraries(data_dir)

    if not args.no_restart:
        start_sublime(exe)
        wait_for_chinese_menu(data_dir)
        # Formatter 启动后可能重写右键菜单，再覆盖一次
        time.sleep(3)
        copy_formatter_menu(data_dir)

    log("安装完成，请继续运行 python scripts/verify.py")


if __name__ == "__main__":
    main()
