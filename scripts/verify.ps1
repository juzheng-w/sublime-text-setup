# 用 PowerShell 检查 Sublime 环境是否安装完成，不依赖 Python。
$ErrorActionPreference = "Stop"
$SkillDir = Split-Path -Parent $PSScriptRoot
$PackagesJson = Join-Path $SkillDir "files\packages.json"
$DataDir = Join-Path $env:APPDATA "Sublime Text"
$RequiredUserFiles = @(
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
    "save_markdown_html.py"
)
$RequiredLibs = @(
    "orjson", "lsp_utils", "sublime_lib", "mdpopups", "pywinpty",
    "backrefs", "markdown", "pyyaml", "pymdown_extensions"
)

function Get-PluginPythonTag {
    $versionFile = Join-Path $DataDir "Packages\Default\.python-version"
    $version = "3.14"
    if (Test-Path $versionFile) {
        $text = (Get-Content $versionFile -Raw).Trim()
        if ($text) { $version = $text }
    }
    return "python" + ($version -replace "\.", "")
}

function Test-LibInstalled([string]$LibDir, [string]$Name) {
    if (-not (Test-Path $LibDir)) { return $false }
    $key = ($Name -replace "-", "_").ToLower()
    foreach ($child in Get-ChildItem $LibDir) {
        $n = $child.Name.ToLower()
        if ($n.StartsWith($key) -and $n.EndsWith(".dist-info")) { return $true }
        if ($n -eq $key) { return $true }
    }
    return $false
}

$errors = @()
$manifest = Get-Content $PackagesJson -Raw -Encoding UTF8 | ConvertFrom-Json
$pc = Join-Path $DataDir "Installed Packages\Package Control.sublime-package"
if (-not ((Test-Path $pc) -and ((Get-Item $pc).Length -gt 10000))) {
    $errors += "缺少 Package Control"
}

foreach ($item in $manifest.packages) {
    $dest = Join-Path $DataDir ("Packages\" + $item.name)
    if (-not (Test-Path $dest)) {
        $errors += "缺少插件 $($item.name)"
    }
}

$userDir = Join-Path $DataDir "Packages\User"
foreach ($name in $RequiredUserFiles) {
    if (-not (Test-Path (Join-Path $userDir $name))) {
        $errors += "缺少用户配置 $name"
    }
}

$menu = Join-Path $DataDir "Packages\Default\Main.sublime-menu"
if (-not ((Test-Path $menu) -and ((Get-Content $menu -Raw -Encoding UTF8) -like "*文件(F)*"))) {
    $errors += "中文菜单未生效"
}

$libDir = Join-Path $DataDir ("Lib\" + (Get-PluginPythonTag))
foreach ($name in $RequiredLibs) {
    if (-not (Test-LibInstalled -LibDir $libDir -Name $name)) {
        $errors += "缺少依赖库 $name"
    }
}

$logSyntax = Join-Path $userDir "日志.sublime-syntax"
if ((Test-Path $logSyntax) -and ((Get-Content $logSyntax -Raw -Encoding UTF8) -notlike "*text.log*")) {
    $errors += "日志高亮语法不完整"
}

if ($errors.Count -gt 0) {
    Write-Host "验证失败:"
    $errors | ForEach-Object { Write-Host " - $_" }
    exit 1
}

Write-Host "验证通过"
Write-Host "配置目录: $DataDir"
Write-Host "依赖库: $libDir"
