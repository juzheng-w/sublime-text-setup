@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================
echo  Sublime 环境安装
echo ========================================
echo.

where python >nul 2>nul
if errorlevel 1 (
    echo [失败] 未找到 Python。请先安装 Python 3.9 及以上，并勾选加入 PATH。
    goto :end
)

where git >nul 2>nul
if errorlevel 1 (
    echo [失败] 未找到 Git。请先安装 Git。
    goto :end
)

where curl >nul 2>nul
if errorlevel 1 (
    echo [失败] 未找到 curl。请确认系统已带 curl，或把它加入 PATH。
    goto :end
)

if not exist "C:\Program Files\Sublime Text\sublime_text.exe" (
    if not exist "%LOCALAPPDATA%\Programs\Sublime Text\sublime_text.exe" (
        echo [失败] 未找到 Sublime Text 4。请先安装后再运行本脚本。
        goto :end
    )
)

echo 开始安装，过程中会关闭并重新打开 Sublime...
echo.
python scripts\install.py
if errorlevel 1 (
    echo.
    echo [失败] 安装没有完成，请把上面的报错发给维护人。
    goto :end
)

echo.
python scripts\verify.py
if errorlevel 1 (
    echo.
    echo [失败] 验收没有通过，请把上面的报错发给维护人。
    goto :end
)

echo.
echo [完成] 验证通过。可以打开 Sublime 使用。

:end
echo.
pause
