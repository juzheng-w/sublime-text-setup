@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================
echo  Sublime 环境安装
echo ========================================
echo.

where curl >nul 2>nul
if errorlevel 1 (
    echo [失败] 未找到 curl。Windows 10 及以上一般自带，请确认系统完整。
    goto :end
)

where powershell >nul 2>nul
if errorlevel 1 (
    echo [失败] 未找到 PowerShell。请确认当前是 Windows 10 或 11。
    goto :end
)

if not exist "C:\Program Files\Sublime Text\sublime_text.exe" (
    if not exist "%LOCALAPPDATA%\Programs\Sublime Text\sublime_text.exe" (
        echo [失败] 未找到 Sublime Text 4。请先安装后再运行本脚本。
        goto :end
    )
)

echo 开始安装，过程中会关闭并重新打开 Sublime...
echo 不需要安装 Python，也不需要安装 Git。
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\install.ps1"
if errorlevel 1 (
    echo.
    echo [失败] 安装没有完成，请把上面的报错发给维护人。
    goto :end
)

echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\verify.ps1"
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
