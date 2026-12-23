import json

import sublime
import sublime_plugin


SETTINGS_FILE = "Auto Format JSON.sublime-settings"
PASTE_COMMANDS = ("paste", "paste_and_indent", "paste_from_history")


def load_settings():
    return sublime.load_settings(SETTINGS_FILE)


def normalize_text(text):
    if text.startswith("\ufeff"):
        text = text[1:]
    return text.strip()


def looks_like_json(text):
    content = normalize_text(text)
    if not content:
        return False
    return (content[0] == "{" and content[-1] == "}") or (
        content[0] == "[" and content[-1] == "]"
    )


def is_valid_json(text):
    try:
        json.loads(normalize_text(text))
        return True
    except Exception:
        return False


def is_minified_json(text):
    # 行数很少但内容较长，按压缩 JSON 处理
    lines = [line for line in text.splitlines() if line.strip()]
    return len(lines) <= 3 and len(text.strip()) > 80


def can_format_view(view):
    if view is None or view.is_read_only() or view.settings().get("is_widget"):
        return False
    max_chars = load_settings().get("max_chars", 2000000)
    return view.size() <= max_chars


def try_format_json(view, only_minified):
    if not can_format_view(view):
        return

    text = view.substr(sublime.Region(0, view.size()))
    if not looks_like_json(text) or not is_valid_json(text):
        return
    if only_minified and not is_minified_json(text):
        return

    view.run_command("pretty_json")
    sublime.status_message("已自动格式化 JSON")


class AutoTryFormatJsonListener(sublime_plugin.EventListener):
    def on_post_text_command(self, view, command_name, args):
        if command_name not in PASTE_COMMANDS:
            return
        if not load_settings().get("auto_format_on_paste", True):
            return
        # 粘贴后稍等一下，确保内容已经写入缓冲区
        sublime.set_timeout(lambda: try_format_json(view, only_minified=False), 10)

    def on_load_async(self, view):
        if not load_settings().get("auto_format_on_open", True):
            return
        try_format_json(view, only_minified=True)
