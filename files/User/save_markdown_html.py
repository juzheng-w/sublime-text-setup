import os

import sublime
import sublime_plugin


def html_path_for(view):
    file_name = view.file_name()
    if not file_name:
        return None
    return os.path.splitext(file_name)[0] + ".html"


class SaveMarkdownHtmlCommand(sublime_plugin.TextCommand):
    """保存 Markdown 为 HTML，并明确告诉用户保存位置。"""

    def run(self, edit):
        view = self.view
        md_file = view.file_name()

        # 未保存的 Markdown 无法推断目录，交给插件自己的另存为窗口
        if not md_file or not os.path.exists(md_file):
            view.run_command(
                "markdown_preview",
                {"parser": "markdown", "target": "save"},
            )
            sublime.message_dialog(
                "当前 Markdown 还没有保存到磁盘。\n"
                "请在接下来弹出的窗口里选择 HTML 的保存位置。"
            )
            return

        html_file = html_path_for(view)
        view.run_command(
            "markdown_preview",
            {"parser": "markdown", "target": "save"},
        )
        # 稍等插件写盘完成，再提示完整路径
        sublime.set_timeout(lambda: self.tell_result(html_file), 300)

    def tell_result(self, html_file):
        if html_file and os.path.exists(html_file):
            sublime.status_message("HTML 已保存到：" + html_file)
            sublime.message_dialog("HTML 已保存到：\n" + html_file)
            return
        sublime.error_message(
            "HTML 保存失败。\n预期位置：\n" + (html_file or "未知")
        )
